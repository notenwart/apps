// SPDX-License-Identifier: MIT
import 'dart:convert';
import 'dart:io';

import '../api/api.g.dart';
import '../api/transport.dart';
import 'markings.dart';
import 'sealed.dart';

/// What was on the shelf when the server was last reached.
class ShelfList {
  const ShelfList({required this.library, required this.at, required this.music});

  /// The library's name.
  final String library;

  /// When the server said so.
  final DateTime at;

  /// The ensembles that are kept, with their works and programmes.
  final List<MyEnsemble> music;
}

/// The shelf was cleared while something was about to be put on it.
class ShelfGone implements Exception {
  const ShelfGone();
}

/// What one account keeps on this device: which ensembles, the list of their music, and the PDFs of the parts.
///
/// Each account of each server has a folder of its own below `accounts/`:
///
///     keep.json                      the ensembles chosen, by id
///     music.sealed                   what they play, as the server last said it
///     parts/<part>_<version>.sealed  the PDFs of the parts, each in one version
///     markings/<part>_<version>.sealed  what is written on them
///     open/                          parts that are only being looked at; emptied at every start
///
/// All but the choice is sealed with the key of the login, and never lies there readable, not even for a moment. Ids that become names of files come from the server, so they are
/// checked first. What changes the folder waits for what changed it before, and nothing is written once it was [clear]ed.
class Shelf {
  Shelf._(this._folder, this._key);

  final Directory _folder;
  final String _key;

  /// The ensembles whose parts are kept, by id.
  Set<String> get chosen => Set.unmodifiable(_chosen);
  Set<String> _chosen = {};

  /// The list as it was last written, `null` without one.
  ShelfList? get list => _list;
  ShelfList? _list;

  /// The version of each part that is here, by the part's id.
  final _parts = <String, int>{};

  /// The same of what is written on them.
  final _marked = <String, int>{};

  /// Counts how often the shelf was cleared: work that began before does not go on.
  int _clearings = 0;

  Future<void> _last = Future.value();

  static final _id = RegExp(r'^[0-9a-f]{8}(-[0-9a-f]{4}){3}-[0-9a-f]{12}$');

  /// The folder's name of an account of a server.
  static String _name(Uri server, String account) {
    if (!_id.hasMatch(account)) throw const NoAnswer(Trouble.stranger, 'account');
    return '${Uri.encodeComponent(server.toString()).replaceAll('*', '%2A')}_$account';
  }

  /// Opens the shelf of an account below [root] with the key of its login, and throws away those of all others: the device
  /// keeps one account's parts. What an early version of the app kept readable is sealed; what does not open with the key is
  /// of no use, goes, and is fetched again.
  static Future<Shelf> open(Directory root, Uri server, String account, {required String key}) async {
    final name = _name(server, account);
    await _removeAllBut(root, name);
    final shelf = Shelf._(Directory(_join(root.path, 'accounts', name)), key);
    await shelf._load();
    return shelf;
  }

  /// Throws away what anyone has kept below [root].
  static Future<void> removeAll(Directory root) => _removeAllBut(root, null);

  /// Throws away the parts of everyone below [root], but not what they chose: for a start without anyone signed in.
  static Future<void> clearAll(Directory root) async {
    await for (final folder in _folders(root)) {
      await Shelf._(folder, '').clear();
    }
  }

  static Future<void> _removeAllBut(Directory root, String? name) async {
    await for (final folder in _folders(root)) {
      if (name == null || !folder.path.endsWith('${Platform.pathSeparator}$name')) await folder.delete(recursive: true);
    }
  }

  static Stream<Directory> _folders(Directory root) async* {
    final accounts = Directory(_join(root.path, 'accounts'));
    if (!await accounts.exists()) return;
    for (final entry in await accounts.list(followLinks: false).toList()) {
      if (entry is Directory) yield entry;
    }
  }

  static String _join(String first, [String? second, String? third]) =>
      [first, ?second, ?third].join(Platform.pathSeparator);

  File get _keepFile => File(_join(_folder.path, 'keep.json'));
  File get _listFile => File(_join(_folder.path, 'music.sealed'));

  /// The list as an early version kept it, readable.
  File get _readableList => File(_join(_folder.path, 'music.json'));
  Directory get _partsFolder => Directory(_join(_folder.path, 'parts'));
  Directory get _markingsFolder => Directory(_join(_folder.path, 'markings'));
  Directory get _openFolder => Directory(_join(_folder.path, 'open'));

  File _partFile(String part, int version) => File(_join(_partsFolder.path, '${part}_$version.sealed'));

  File _markingsFile(String part, int version) => File(_join(_markingsFolder.path, '${part}_$version.sealed'));

  SealedFile _sealedMarkings(File file, String part, int version) =>
      SealedFile(file, about: 'markings $part $version', key: _key);

  SealedFile _sealedList(File file) => SealedFile(file, about: 'music', key: _key);

  SealedFile _sealedPart(File file, String part, int version) =>
      SealedFile(file, about: 'part $part $version', key: _key);

  static int versionOf(MyPart part) => part.updatedAt.microsecondsSinceEpoch;

  /// The version of what is written on a part that has something on it.
  static int markingsOf(MyPart part) => part.markedAt!.microsecondsSinceEpoch;

  Future<void> _load() async {
    await _partsFolder.create(recursive: true);
    await _markingsFolder.create(recursive: true);
    if (await _openFolder.exists()) await _openFolder.delete(recursive: true);
    if (await _json(_keepFile) case {'ensembles': final List<Object?> ensembles}) _chosen = {...ensembles.cast()};
    await _sealReadable();
    if (!await _listFile.exists()) return _startAnew();
    final Object? list;
    try {
      list = jsonDecode(utf8.decode(await Sealing.instance.read(_sealedList(_listFile))));
    } on Unsealable {
      return _startAnew();
    } on FormatException {
      return _loadFiles();
    }
    try {
      if (list case {'library': final String library, 'at': final String at, 'music': final List<Object?> music}) {
        _list = ShelfList(
          library: library,
          at: DateTime.parse(at),
          music: [for (final one in music) MyEnsemble.fromJson(one! as Map<String, Object?>)],
        );
      }
    } on Object {
      // Written by another version of the app: the server says it again.
    }
    await _loadFiles();
  }

  /// The list is written before the first part comes: without one that opens, the key is not the one of the parts either.
  Future<void> _startAnew() async {
    for (final entry in [_partsFolder, _markingsFolder, _listFile]) {
      await _throwAway(entry);
    }
    await _partsFolder.create(recursive: true);
    await _markingsFolder.create(recursive: true);
  }

  /// Seals what an early version of the app kept readable. What cannot be sealed – the disk is full, say – goes all the same,
  /// and is fetched again. The list comes first, so that the parts are of use wherever this is cut off.
  Future<void> _sealReadable() async {
    if (await _readableList.exists()) {
      await _seal(_readableList, _listFile, _sealedList);
    }
    final name = RegExp(r'^(.{36})_(\d+)\.pdf$');
    for (final file in await _partsFolder.list(followLinks: false).toList()) {
      final match = name.firstMatch(file.uri.pathSegments.last);
      if (file is! File || match == null || !_id.hasMatch(match[1]!)) continue;
      final (part, version) = (match[1]!, int.parse(match[2]!));
      await _seal(file, _partFile(part, version), (file) => _sealedPart(file, part, version));
    }
  }

  static Future<void> _seal(File readable, File to, SealedFile Function(File) as) async {
    try {
      final beside = File('${to.path}.new');
      await _writeSealed(as(beside), readable.openRead());
      await beside.rename(to.path);
    } on FileSystemException {
      // Said above.
    }
    await readable.delete();
  }

  static Future<void> _writeSealed(SealedFile to, Stream<List<int>> content) async {
    final out = await Sealing.instance.create(to);
    var whole = false;
    try {
      await for (final piece in content) {
        await out.take(piece);
      }
      await out.finish();
      whole = true;
    } finally {
      if (!whole) await out.giveUp();
    }
  }

  Future<void> _loadFiles() async {
    await _loadFolder(_partsFolder, _parts, _partFile);
    await _loadFolder(_markingsFolder, _marked, _markingsFile);
  }

  static Future<void> _loadFolder(
    Directory folder,
    Map<String, int> versions,
    File Function(String, int) fileOf,
  ) async {
    final name = RegExp(r'^(.{36})_(\d+)\.sealed$');
    for (final file in await folder.list(followLinks: false).toList()) {
      final match = name.firstMatch(file.uri.pathSegments.last);
      if (match == null || !_id.hasMatch(match[1]!)) {
        // Half a file, of a download that was cut off.
        await file.delete(recursive: true);
        continue;
      }
      final version = int.parse(match[2]!);
      final other = versions[match[1]!];
      if (other == null || other < version) versions[match[1]!] = version;
      if (other != null) await fileOf(match[1]!, other < version ? other : version).delete();
    }
  }

  static Future<Object?> _json(File file) async {
    try {
      return jsonDecode(await file.readAsString());
    } on FileSystemException {
      return null;
    } on FormatException {
      return null;
    }
  }

  /// Runs [work] after what was asked before; it fails with [ShelfGone] if the shelf is cleared meanwhile – or was since
  /// [since], for a step of something that began then.
  Future<T> _inTurn<T>(Future<T> Function() work, {int? since}) {
    final clearing = since ?? _clearings;
    final turn = _last.then((_) {
      if (clearing != _clearings) throw const ShelfGone();
      return work();
    });
    _last = turn.then((_) {}, onError: (_) {});
    return turn;
  }

  /// A file is written beside its place and then moved there, so that it is never there by half.
  static Future<void> _write(File file, Object json) async {
    final beside = File('${file.path}.new');
    await beside.writeAsString(jsonEncode(json), flush: true);
    await beside.rename(file.path);
  }

  /// Chooses an ensemble or no longer does. Its parts come and go with the next [update].
  Future<void> choose(String ensemble, bool keep) => _inTurn(() async {
    final chosen = {..._chosen};
    if (!(keep ? chosen.add(ensemble) : chosen.remove(ensemble))) return;
    await _write(_keepFile, {'ensembles': chosen.toList()});
    _chosen = chosen;
  });

  /// Whether a part is here, in this version or – with `anyVersion` – in an older one.
  bool has(MyPart part, {bool anyVersion = false}) {
    final version = _parts[part.id];
    return version != null && (anyVersion || version == versionOf(part));
  }

  /// The file of a part that is here, `null` if it is not.
  SealedFile? file(MyPart part) => switch (_parts[part.id]) {
    final version? => _sealedPart(_partFile(part.id, version), part.id, version),
    null => null,
  };

  /// Brings the shelf to what the server says: first what is not one's own any more goes, then what is new or changed is
  /// fetched, one after the other: every part, then what is written on them. [fetch] hands a part's PDF to what takes it,
  /// [fetchMarkings] asks for what is written on it. Returns the parts that are still missing because the
  /// server does not have them ready; stops at the first [NoAnswer], with everything until then in place. [at] is when the
  /// server said so, if not now.
  Future<int> update({
    required String library,
    required List<MyEnsemble> music,
    required Future<void> Function(MyPart part, Future<Receiver> Function() to) fetch,
    required Future<List<LayerView>> Function(MyPart part) fetchMarkings,
    void Function(int done, int all)? progress,
    DateTime? at,
  }) async {
    final clearing = _clearings;
    // Cleared since: what the server said then does not count any more.
    void current() {
      if (clearing != _clearings) throw const ShelfGone();
    }

    final kept = [
      for (final one in music)
        if (_chosen.contains(one.ensemble.id)) one,
    ];
    final wanted = {
      for (final one in kept)
        for (final work in one.works)
          for (final part in work.parts) _checked(part.id): part,
    };
    await _inTurn(() async {
      for (final part in {..._parts.keys, ..._marked.keys}) {
        if (!wanted.containsKey(part)) await _drop(part);
      }
      for (final part in wanted.values) {
        if (part.markedAt == null) await _dropMarkings(part.id);
      }
      final list = ShelfList(library: library, at: at ?? DateTime.now(), music: kept);
      final json = jsonEncode({
        'library': library,
        'at': list.at.toUtc().toIso8601String(),
        'music': [for (final one in kept) one.toJson()],
      });
      final beside = File('${_listFile.path}.new');
      await _writeSealed(_sealedList(beside), Stream.value(utf8.encode(json)));
      await beside.rename(_listFile.path);
      _list = list;
    }, since: clearing);
    final missing = [
      for (final part in wanted.values)
        if (!has(part)) part,
    ];
    var notReady = 0;
    for (final (i, part) in missing.indexed) {
      current();
      progress?.call(i, missing.length);
      final beside = File('${_partFile(part.id, versionOf(part)).path}.new');
      try {
        await fetch(part, () => Sealing.instance.create(_sealedPart(beside, part.id, versionOf(part))));
      } on Refused catch (refused) {
        if (refused.signedOut) rethrow;
        if (refused.certain && (refused.status == 403 || refused.status == 404)) {
          // Not one's own any more since a moment ago.
          await _inTurn(() => _drop(part.id), since: clearing);
        } else {
          notReady++;
        }
        continue;
      } on FileSystemException {
        // The shelf was cleared, and the folder with it; or the disk is full, which is said.
        current();
        rethrow;
      }
      try {
        await _inTurn(() async {
          // Deselected while it came.
          if (!_chosen.any((id) => kept.any((one) => one.ensemble.id == id && _plays(one, part.id)))) return;
          final before = _parts[part.id];
          await beside.rename(_partFile(part.id, versionOf(part)).path);
          _parts[part.id] = versionOf(part);
          if (before != null && before != versionOf(part)) await _delete(_partFile(part.id, before));
        }, since: clearing);
      } finally {
        await _delete(beside);
      }
    }
    progress?.call(missing.length, missing.length);
    for (final part in wanted.values) {
      if (part.markedAt == null || hasMarkings(part)) continue;
      current();
      final List<LayerView> layers;
      try {
        layers = await fetchMarkings(part);
      } on Refused catch (refused) {
        if (refused.signedOut) rethrow;
        if (refused.certain && (refused.status == 403 || refused.status == 404)) {
          await _inTurn(() => _dropMarkings(part.id), since: clearing);
        } else {
          notReady++;
        }
        continue;
      }
      await _inTurn(() async {
        if (!_chosen.any((id) => kept.any((one) => one.ensemble.id == id && _plays(one, part.id)))) return;
        final (before, version) = (_marked[part.id], markingsOf(part));
        final beside = File('${_markingsFile(part.id, version).path}.new');
        final json = jsonEncode([for (final layer in layers) layer.toJson()]);
        await _writeSealed(_sealedMarkings(beside, part.id, version), Stream.value(utf8.encode(json)));
        await beside.rename(_markingsFile(part.id, version).path);
        _marked[part.id] = version;
        if (before != null && before != version) await _delete(_markingsFile(part.id, before));
      }, since: clearing);
    }
    return notReady;
  }

  static bool _plays(MyEnsemble ensemble, String part) =>
      ensemble.works.any((work) => work.parts.any((one) => one.id == part));

  static String _checked(String id) => _id.hasMatch(id) ? id : throw const NoAnswer(Trouble.stranger, 'part');

  /// Whether what is written on a part is here as the server has it now.
  bool hasMarkings(MyPart part) => part.markedAt != null && _marked[part.id] == markingsOf(part);

  /// What is written on a part as it is here, `null` if it is not. Throws [Unsealable] if it is damaged; then it is gone.
  Future<Markings?> markings(MyPart part) => _inTurn(() async {
    final version = _marked[part.id];
    if (version == null) return null;
    try {
      final file = _sealedMarkings(_markingsFile(part.id, version), part.id, version);
      final json = jsonDecode(utf8.decode(await Sealing.instance.read(file))) as List<Object?>;
      return Markings([
        for (final one in json) LayerView.fromJson(one! as Map<String, Object?>),
      ], old: !hasMarkings(part));
    } on Object {
      // Damaged, or of another version of the app.
      await _dropMarkings(part.id);
      throw const Unsealable();
    }
  });

  Future<void> _dropMarkings(String part) async {
    final version = _marked[part];
    if (version == null) return;
    await _delete(_markingsFile(part, version));
    _marked.remove(part);
  }

  Future<void> _drop(String part) async {
    await _dropMarkings(part);
    final version = _parts[part];
    if (version == null) return;
    await _delete(_partFile(part, version));
    _parts.remove(part);
  }

  static Future<void> _delete(File file) async {
    try {
      await file.delete();
    } on PathNotFoundException {
      // Gone already.
    }
  }

  int _opened = 0;

  /// Lets go of a part that turned out to be damaged, so that it is fetched again.
  Future<void> letGo(MyPart part) => _inTurn(() async {
    // It is not taken for one that is here, also if the system does not let it go.
    final version = _parts.remove(part.id);
    if (version != null) await _delete(_partFile(part.id, version));
  });

  /// A file for a part that is only looked at: whoever asked for it deletes it, or the next start does.
  Future<SealedFile> passing(MyPart part) => _inTurn(() async {
    await _openFolder.create(recursive: true);
    final file = File(_join(_openFolder.path, '${_checked(part.id)}_${_opened++}.sealed'));
    return _sealedPart(file, part.id, versionOf(part));
  });

  /// Throws away the parts and the list. What was chosen stays, so that the same account finds its parts again.
  Future<void> clear() => _gone(() async {
    for (final entry in [
      _partsFolder,
      _markingsFolder,
      _openFolder,
      _listFile,
      File('${_listFile.path}.new'),
      _readableList,
    ]) {
      await _throwAway(entry);
    }
    await _partsFolder.create(recursive: true);
    await _markingsFolder.create(recursive: true);
  });

  /// Throws away everything, also what was chosen.
  Future<void> remove() => _gone(() async {
    _chosen = {};
    await _throwAway(_folder);
  });

  /// Deletes a file or a folder, also while a download that was just stopped still writes into it: then the folder is not
  /// empty at the last moment, and it is tried again.
  static Future<void> _throwAway(FileSystemEntity entry) async {
    for (var left = 40; ; left--) {
      try {
        if (await entry.exists()) await entry.delete(recursive: true);
        return;
      } on FileSystemException {
        if (left == 0) rethrow;
        await Future<void>.delayed(const Duration(milliseconds: 50));
      }
    }
  }

  Future<void> _gone(Future<void> Function() work) {
    _clearings++;
    _parts.clear();
    _marked.clear();
    _list = null;
    return _inTurn(work);
  }
}
