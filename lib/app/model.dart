// SPDX-License-Identifier: MIT
import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';

import '../api/api.g.dart';
import '../api/sessions.dart';
import '../api/transport.dart';
import 'local.dart';
import 'login.dart';
import 'markings.dart';
import 'sealed.dart';
import 'shelf.dart';

/// Why the page for signing in is shown, if there is more to say than that nobody is signed in.
enum Farewell {
  /// The server ended the session, or its time was over.
  ended,

  /// Signed out here, but the server was not told: it ends the session when its time is over.
  notTold,

  /// The system's key store or the app's folder does not open.
  locked,
}

/// Why signing in stopped after the password was right.
enum Unfit {
  /// The account has a passkey as its only second factor.
  passkey,

  /// The organisation asks for a second factor, and the account has none yet.
  setUp,

  /// The system's key store did not take the session.
  keyStore,
}

class SignInStopped implements Exception {
  const SignInStopped(this.why);

  final Unfit why;
}

/// A part that can be read now. [close] lets go of a file that was only fetched to be looked at.
class OpenPart {
  const OpenPart(this.file, {this.old = false, this._passing = false});

  final SealedFile file;

  /// An older version: the server has a newer one, but cannot be reached.
  final bool old;
  final bool _passing;

  Future<void> close() async {
    if (!_passing) return;
    try {
      await file.file.delete();
    } on FileSystemException {
      // The next start tries again.
    }
  }
}

/// Everything the pages show, and everything they can do.
class AppModel extends ChangeNotifier {
  AppModel(this.root, {this.local}) {
    local?.addListener(_changed);
    // What was shown is not to be read without the program: its page says why, and how to go on.
    local?.onEnded = () => _again?.cancel();
  }

  /// notenwart on this computer; `null` where the app cannot have it.
  final LocalMusic? local;

  /// Whether the music that is shown, or is about to be, is this computer's own.
  bool get isLocal => login?.local ?? _opening?.local ?? false;

  /// Signed in on this computer before, while its program starts.
  Login? _opening;
  DateTime? _renewed;

  /// The app's own folder.
  final Directory root;

  /// Whether the app is still finding out who is signed in.
  bool starting = true;

  /// Who is signed in.
  Login? get login => _session?.login;

  /// Who was signed in before, to have less to type.
  Login? before;
  Farewell? farewell;

  _Session? _session;

  /// The library's name.
  String? library;

  /// Whoever is signed in is in no library (any more).
  bool outside = false;

  /// Their ensembles; without a connection those kept on the device. `null` until it is known.
  List<MyEnsemble>? music;

  /// Why what is shown is what the device has; `null` if the server said it.
  NoAnswer? offline;

  /// When the server said what is shown.
  DateTime? asOf;

  /// Parts are being fetched to be kept: how many of how many.
  (int, int)? fetching;

  /// Parts could not be kept: the device has no room, or does not let the app write.
  bool noRoom = false;

  Timer? _again;
  Future<void>? _refreshing;
  bool _refreshAgain = false;
  bool _disposed = false;

  Set<String> get kept => _session?.shelf.chosen ?? const {};

  bool isKept(MyPart part) => _session?.shelf.has(part, anyVersion: true) ?? false;

  /// Whether a part can be opened right now.
  bool canOpen(MyPart part) => offline == null || isKept(part);

  void _changed() {
    if (!_disposed) notifyListeners();
  }

  /// Finds out who is signed in, shows what the device has, and asks the server.
  Future<void> start() async {
    starting = true;
    farewell = null;
    _changed();
    try {
      var login = await Login.read();
      if (login == null) {
        await Shelf.removeAll(root);
      } else if (login.local) {
        if (local != null) {
          _opening = login;
          // It takes a while, and its page shows how far it is.
          unawaited(useThisComputer());
        }
      } else if (login.token == null) {
        await Shelf.clearAll(root);
        before = login;
        farewell = Farewell.ended;
      } else {
        if (login.key == null) {
          // Of an early version of the app, which kept the parts readable. First the key is safe, then they are sealed.
          login = login.withKey(await Sealing.instance.newKey());
          await login.keep();
        }
        await _begin(login);
      }
    } on Object {
      // Nothing is thrown away: whose parts these are is only not known now.
      farewell = Farewell.locked;
    }
    starting = false;
    _changed();
    if (_session != null) unawaited(refresh());
  }

  /// Plays from a library on this computer: fetches and starts notenwart if need be. [name] is what the person is called there and
  /// [library] what their music is, said the first time. If it does not work, [local] says why.
  Future<void> useThisComputer({String? name, String? library}) async {
    final local = this.local!;
    // notenwart takes no other than these.
    final language = PlatformDispatcher.instance.locales
        .map((locale) => locale.languageCode)
        .firstWhere(const ['en', 'de', 'pl'].contains, orElse: () => 'en');
    final opened = await local.open(name: name, library: library, language: language);
    if (opened == null || _disposed) return;
    final (server, session) = opened;
    try {
      final known = login ?? _opening;
      final same = known != null && known.local && known.account == session.account;
      final key = (same ? known.key : null) ?? await Sealing.instance.newKey();
      await _take(Login.of(server, session, key: key, local: true));
      _opening = null;
      local.arrived();
    } on Object catch (error) {
      await local.close();
      local.failed(error);
    }
  }

  /// Plays from this computer's own library no longer: notenwart ends here. The library stays where it is.
  Future<void> leaveThisComputer() async {
    final session = _session;
    _leave();
    _opening = null;
    _changed();
    try {
      await Login.forget();
    } on Object {
      // The next start opens the library again, and it can be left again.
    }
    try {
      await session?.shelf.remove();
    } on FileSystemException {
      // The next start throws it away.
    }
    session?.transport.close();
    await local?.close();
  }

  /// Begins again on this computer, as the library there cannot be opened: it is put beside, and the first page asks anew.
  Future<void> beginAnew() async {
    try {
      await local!.setAside();
    } on FileSystemException catch (error) {
      local!.failed(error);
      return;
    }
    await leaveThisComputer();
  }

  /// An address for the browser, where music is added and managed: this computer's notenwart, signed in.
  Future<Uri> browser() => local!.browser(_session!.transport);

  Future<void> _begin(Login login) async {
    final shelf = await Shelf.open(root, login.server, login.account, key: login.key!);
    _session = _Session(login, shelf);
    before = null;
    farewell = null;
    outside = false;
    offline = null;
    _showShelf();
  }

  void _showShelf() {
    final list = _session?.shelf.list;
    library = list?.library;
    music = list?.music;
    asOf = list?.at;
  }

  /// Asks [server] whether it is a notenwart, before anyone sends it a password.
  static Future<void> check(Uri server) async {
    final transport = Transport(server);
    try {
      await NotenwartApi(transport).status();
    } on Refused catch (refused) {
      if (!refused.signedOut) throw const NoAnswer(Trouble.stranger);
    } finally {
      transport.close();
    }
  }

  /// Signs in. If the account has a second factor, [askCode] is asked for a code until one is right; it is told whether the
  /// one before was wrong, and answers `null` to give up. Returns whether somebody is signed in now.
  Future<bool> signIn({
    required Uri server,
    required String address,
    required String password,
    required Future<String?> Function(bool wrong) askCode,
  }) async {
    await check(server);
    final transport = Transport(server);
    final sessions = Sessions(transport);
    final known = login ?? before;
    try {
      final session = await sessions.make(
        address: address,
        password: password,
        device: known?.server == server && known?.address == address ? known?.device : null,
      );
      transport.token = session.token;
      var taken = false;
      try {
        final passed = switch (await sessions.needs()) {
          Needs.nothing => true,
          Needs.code => await _code(sessions, askCode),
          Needs.passkey => throw const SignInStopped(Unfit.passkey),
          Needs.setUp => throw const SignInStopped(Unfit.setUp),
        };
        if (!passed) return false;
        // Signing in anew before the time is over: the parts stay, and so does their key.
        final same = login?.server == server && login?.account == session.account;
        final key = (same ? login?.key : null) ?? await Sealing.instance.newKey();
        await _take(Login.of(server, session, key: key));
        return taken = true;
      } finally {
        if (!taken) await _end(sessions);
      }
    } finally {
      transport.close();
    }
  }

  static Future<bool> _code(Sessions sessions, Future<String?> Function(bool wrong) askCode) async {
    for (var wrong = false; ; wrong = true) {
      final code = await askCode(wrong);
      if (code == null) return false;
      try {
        await sessions.code(code);
        return true;
      } on Refused catch (refused) {
        if (refused.status == 429) rethrow;
      }
    }
  }

  Future<void> _take(Login login) async {
    try {
      await login.keep();
    } on Object {
      throw const SignInStopped(Unfit.keyStore);
    }
    final last = _session;
    if (last != null && last.login.server == login.server && last.login.account == login.account) {
      _session = _Session(login, last.shelf);
    } else {
      await last?.shelf.remove();
      await _begin(login);
    }
    if (last != null) unawaited(_end(Sessions(last.transport)).whenComplete(last.transport.close));
    _changed();
    unawaited(refresh());
  }

  /// Ends a session at the server. Returns whether the server knows.
  static Future<bool> _end(Sessions sessions) async {
    try {
      await sessions.end().timeout(const Duration(seconds: 5));
      return true;
    } on Refused catch (refused) {
      // Over already.
      return refused.signedOut;
    } on Object {
      return false;
    }
  }

  /// Signs out: everything of the account goes from the device, and the session ends at the server.
  Future<void> signOut() async {
    final session = _session;
    if (session == null) return;
    _leave();
    _changed();
    // The login first: whatever stops the app now, the next start finds nobody signed in and throws away the rest.
    try {
      await Login.forget();
    } on Object {
      // The session ends at the server all the same, so what is still in the key store is of no use.
    }
    try {
      await session.shelf.remove();
    } on FileSystemException {
      // The next start throws it away; the session has to end all the same.
    }
    final told = await _end(Sessions(session.transport));
    session.transport.close();
    if (!told && _session == null) {
      farewell = Farewell.notTold;
      _changed();
    }
  }

  /// The server ended the session: the parts go, since it may be that the account was closed. What was chosen stays.
  Future<void> _sessionOver(_Session session) async {
    if (session != _session) return;
    if (session.login.local) return _renew(session);
    _leave();
    before = session.login.ended();
    farewell = Farewell.ended;
    _changed();
    try {
      await before!.keep();
    } on Object {
      // The next start asks the server again, and comes here again.
    }
    // First, so that nothing more comes.
    session.transport.close();
    try {
      await session.shelf.clear();
    } on FileSystemException {
      // The next start does it.
    }
  }

  /// On this computer there is a new session for the asking, and nothing goes because one is over.
  Future<void> _renew(_Session session) async {
    final now = DateTime.now();
    final last = _renewed;
    _renewed = now;
    try {
      if (last != null && now.difference(last) < const Duration(minutes: 1)) {
        throw const NoAnswer(Trouble.broken, 'session');
      }
      final renewed = await local!.session();
      if (session != _session) return;
      await _take(Login.of(session.login.server, renewed, key: session.login.key, local: true));
    } on Object catch (error) {
      if (session == _session) local!.failed(error);
    }
  }

  void _leave() {
    _again?.cancel();
    _session = null;
    music = null;
    library = null;
    asOf = null;
    offline = null;
    fetching = null;
    outside = false;
    noRoom = false;
    before = null;
    farewell = null;
  }

  /// Asks the server what there is, and brings what is kept on the device to it. Asked again meanwhile, it does so once more.
  Future<void> refresh() {
    if (_refreshing case final running?) {
      _refreshAgain = true;
      return running;
    }
    return _refreshing = () async {
      try {
        do {
          _refreshAgain = false;
          await _refresh();
        } while (_refreshAgain);
      } finally {
        _refreshing = null;
      }
    }();
  }

  Future<void> _refresh() async {
    final session = _session;
    if (session == null) return;
    _again?.cancel();
    bool current() => session == _session;
    var again = false;
    try {
      final status = await session.api.status();
      final ensembles = status.library == null ? const <MyEnsemble>[] : await session.api.music();
      if (!current()) return;
      library = status.library?.name;
      outside = status.library == null;
      music = ensembles;
      offline = null;
      asOf = DateTime.now();
      _changed();
      if (outside) {
        await session.shelf.clear();
      } else {
        final notReady = await session.shelf.update(
          library: library!,
          music: ensembles,
          fetch: (part, to) => session.api.partFile(part: part.id, to: to),
          fetchMarkings: (part) => session.api.markings(part: part.id),
          progress: (done, all) {
            if (!current()) return;
            fetching = done < all ? (done, all) : null;
            _changed();
          },
        );
        again = notReady > 0;
      }
      noRoom = false;
    } on Refused catch (refused) {
      if (refused.signedOut) return _sessionOver(session);
      if (current()) _noAnswer(const NoAnswer(Trouble.broken));
      again = true;
    } on NoAnswer catch (trouble) {
      if (current()) _noAnswer(trouble);
      again = true;
    } on ShelfGone {
      return;
    } on FileSystemException {
      if (current()) noRoom = true;
    }
    if (!current()) return;
    fetching = null;
    if (again) _again = Timer(const Duration(minutes: 1), refresh);
    _changed();
  }

  void _noAnswer(NoAnswer trouble) {
    offline = trouble;
    // What the server said a moment ago is newer than what the device has.
    if (music == null) _showShelf();
  }

  /// Keeps an ensemble's parts on the device, or no longer does.
  Future<void> keep(MyEnsemble ensemble, bool keep) async {
    final session = _session;
    if (session == null) return;
    try {
      await session.shelf.choose(ensemble.ensemble.id, keep);
    } on ShelfGone {
      return;
    } on FileSystemException {
      noRoom = true;
    }
    _changed();
    // Without a connection it is the device alone that lets go of them; what was chosen is fetched later.
    final list = session.shelf.list;
    if (!keep && offline != null && list != null) {
      try {
        await session.shelf.update(
          library: list.library,
          music: list.music,
          at: list.at,
          fetch: (_, _) => throw const NoAnswer(Trouble.unreachable),
          fetchMarkings: (_) => throw const NoAnswer(Trouble.unreachable),
        );
      } on Exception {
        // The next refresh does it.
      }
      _changed();
    }
    await refresh();
  }

  /// A part to read: from the device if it is there as it is now, else from the server, else as the device has it.
  Future<OpenPart> open(MyPart part) async {
    final session = _session;
    if (session == null) throw const Refused(401);
    final shelf = session.shelf;
    if (shelf.has(part)) return OpenPart(shelf.file(part)!);
    final SealedFile file;
    try {
      file = await shelf.passing(part);
      await session.api.partFile(part: part.id, to: () => Sealing.instance.create(file));
    } on NoAnswer {
      if (shelf.file(part) case final kept?) return OpenPart(kept, old: true);
      rethrow;
    } on Refused catch (refused) {
      if (refused.signedOut) {
        await _sessionOver(session);
      } else if (refused.certain && refused.status != 409) {
        // Not one's own any more: the list is out of date.
        unawaited(refresh());
      }
      rethrow;
    }
    final open = OpenPart(file, passing: true);
    if (shelf != _session?.shelf) {
      // Signed out while it came.
      await open.close();
      throw const ShelfGone();
    }
    return open;
  }

  /// What is written on a part: from the device if it is there as it is now, else from the server, else as the device has it.
  /// `null` if there is nothing.
  Future<Markings?> markings(MyPart part) async {
    final session = _session;
    if (session == null || part.markedAt == null) return null;
    Markings? kept;
    try {
      kept = await session.shelf.markings(part);
    } on Unsealable {
      // It is fetched again.
    }
    if (kept != null && !kept.old) return kept;
    try {
      return Markings(await session.api.markings(part: part.id));
    } on NoAnswer {
      if (kept != null) return kept;
      rethrow;
    } on Refused catch (refused) {
      if (refused.signedOut) await _sessionOver(session);
      rethrow;
    }
  }

  /// A part that was kept does not open any more: it goes, and comes again from the server as soon as there is a connection.
  Future<void> damaged(MyPart part) async {
    try {
      await _session?.shelf.letGo(part);
    } on ShelfGone {
      return;
    } on FileSystemException {
      // The next start tries again.
    }
    _changed();
    unawaited(refresh());
  }

  @override
  void dispose() {
    _disposed = true;
    _again?.cancel();
    _session?.transport.close();
    local?.dispose();
    super.dispose();
  }
}

/// Somebody signed in: their login, the connection with it, and what they keep.
class _Session {
  _Session(this.login, this.shelf) : transport = Transport(login.server, token: login.token);

  final Login login;
  final Shelf shelf;
  final Transport transport;

  late final api = NotenwartApi(transport);
}
