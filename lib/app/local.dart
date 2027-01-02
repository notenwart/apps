// SPDX-License-Identifier: MIT
// notenwart on this computer: the app starts the program that came with it, gets a session from it, and ends it. What it says and what it
// is asked beyond the open API is in README.md, "On this computer".

import 'dart:async';
import 'dart:io';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:kernoid_shell/kernoid_shell.dart' show KeyStore;

import '../api/sessions.dart';
import '../api/transport.dart';
import '../local/beside.dart';
import '../local/program.dart';

/// What is being done before the music of this computer is there.
enum LocalStep { starting, migrating, keyStore, failed }

class LocalMusic extends ChangeNotifier {
  LocalMusic(
    Directory root, {
    required this.program,
    this.port = defaultPort,
    this.slowAfter = const Duration(seconds: 10),
  }) : data = Directory([root.path, 'local', 'data'].join(Platform.pathSeparator));

  /// notenwart on this computer, if the app came with it. `--dart-define=NOTENWART_PROGRAM=…` names another one, for whoever
  /// works on either of the two; on a Mac the App Sandbox lets the app start only what is in it (`scripts/program.sh try`).
  static LocalMusic? here(Directory root) {
    if (!Platform.isMacOS && !Platform.isWindows && !Platform.isLinux) return null;
    const named = String.fromEnvironment('NOTENWART_PROGRAM');
    final beside = ProgramBeside.find('notenwart');
    if (named.isEmpty && beside == null) return null;
    if (beside != null) LicenseRegistry.addLicense(() => licences(beside.texts));
    return LocalMusic(
      root,
      program: [named.isEmpty ? beside!.program.path : named],
      port: const int.fromEnvironment('NOTENWART_PORT', defaultValue: defaultPort),
    );
  }

  /// What the program brings along, for the page with the licences: its own, with the address of its source, and those of
  /// what others made.
  static Stream<LicenseEntry> licences(Directory texts) async* {
    File text(String name) => File('${texts.path}${Platform.pathSeparator}$name');
    yield LicenseEntryWithLineBreaks(const [
      'notenwart (program on this computer)',
    ], '${await text('SOURCE.txt').readAsString()}\n\n${await text('LICENSE').readAsString()}');
    for (final name in ['licenses.txt', 'web-app-licenses.txt']) {
      if (!await text(name).exists()) continue;
      yield LicenseEntryWithLineBreaks(const ['notenwart: what others made'], await text(name).readAsString());
    }
  }

  /// Always the same, since the browser keeps what it knows of a notenwart by its address.
  static const defaultPort = 8049;

  /// Where the library is. The app never deletes it.
  final Directory data;

  /// The program, with its first arguments.
  final List<String> program;
  final int port;

  /// How long the program may say nothing before the page says that it takes long.
  final Duration slowAfter;

  /// What is going on; `null` if nothing is: it runs, or is not used.
  LocalStep? step;

  /// It has said nothing for a while.
  bool slow = false;

  /// Why it [LocalStep.failed]: [ProgramEnded], or what went wrong while asking for a session.
  Object? trouble;

  /// Told when the program ends though nobody wanted that.
  void Function()? onEnded;

  LocalProgram? _running;
  Uri? _address;
  String _secret = '';

  /// What the person is called, for as long as the library has not been made: trying again does not ask once more.
  String? _name;

  /// What the library is called at first; it can be changed in the browser.
  String? _library;
  Timer? _silence;

  /// Counts the openings: what an earlier one still brings does not count.
  int _openings = 0;
  bool _disposed = false;

  /// Whether there is a library here from before.
  bool get hasLibrary => data.existsSync() && data.listSync().isNotEmpty;

  /// Whether it is the library's key that is missing: then trying again does not help, unless somebody brings the key back.
  bool get keyGone => switch (trouble) {
    ProgramEnded(code: 'key') => true,
    _ => false,
  };

  /// Puts a library that nobody can open beside, so that there is room for a new one. Nothing of it is deleted: its key may turn
  /// up in a backup.
  Future<void> setAside() async {
    await close();
    if (!hasLibrary) return;
    final now = DateTime.now().toIso8601String().substring(0, 19).replaceAll(':', '-');
    for (var tries = 1; ; tries++) {
      final beside = Directory('${data.path}-$now${tries == 1 ? '' : '-$tries'}');
      if (beside.existsSync()) continue;
      await data.rename(beside.path);
      return;
    }
  }

  void _show(LocalStep? now, {Object? why}) {
    _silence?.cancel();
    slow = false;
    step = now;
    trouble = why;
    if (now == LocalStep.starting || now == LocalStep.keyStore || now == LocalStep.migrating) {
      _silence = Timer(slowAfter, () {
        slow = true;
        _tell();
      });
    }
    _tell();
  }

  void _tell() {
    if (!_disposed) notifyListeners();
  }

  /// Starts the program, and gets a session: where it answers, and who one is there. `null` if it did not
  /// work – [step] and [trouble] then say why – or if it was stopped.
  Future<(Uri, NewSession)?> open({String? name, String? library, required String language}) async {
    final opening = ++_openings;
    bool current() => opening == _openings && !_disposed;
    _name = name ?? _name;
    _library = library ?? _library;
    await _end();
    if (!current()) return null;
    try {
      final key = await _key();
      if (!current()) return null;
      _show(LocalStep.starting);
      await data.create(recursive: true);
      final address = await _start(key: key, name: _name, language: language, current: current);
      if (address == null || !current()) return null;
      final session = await this.session();
      if (!current()) return null;
      return (address, session);
    } on Object catch (error) {
      if (!current()) return null;
      await _end();
      _show(LocalStep.failed, why: error);
      return null;
    }
  }

  /// The integration test keeps its key apart, as it does its login.
  static const _keyName = bool.fromEnvironment('NOTENWART_TEST') ? 'notenwart.library.test' : 'notenwart.library';

  /// What the library is encrypted with. It is the app's to keep, so that the program never asks the system's key store, which
  /// on a Mac would ask the person anew after every update of it. It is made once, before there is a library, and stays when the
  /// library is left. A library whose key is gone is not opened with a new one: that would only hide what is lost.
  Future<String> _key() async {
    final String? kept;
    try {
      kept = await KeyStore.instance.read(key: _keyName);
    } on Object catch (error) {
      throw ProgramEnded('key_store', '$error');
    }
    if (kept != null) return kept;
    if (hasLibrary) throw const ProgramEnded('key');
    final made = _random();
    try {
      await KeyStore.instance.write(key: _keyName, value: made);
      if (await KeyStore.instance.read(key: _keyName) == made) return made;
    } on Object catch (error) {
      throw ProgramEnded('key_store', '$error');
    }
    throw const ProgramEnded('key_store');
  }

  Future<Uri?> _start({
    required String key,
    required String? name,
    required String language,
    required bool Function() current,
  }) async {
    // One that the app has just left may take a moment to go.
    for (var tries = 0; ; tries++) {
      // Known to the two alone, for as long as the program runs.
      final secret = _random();
      final running = await LocalProgram.start(
        program.first,
        [...program.skip(1), 'local', '--app', '--dir', data.path, '--port', '$port'],
        first: {'secret': secret, 'key': key, 'name': ?name, 'library': ?_library, 'language': language},
        heard: (state) {
          if (!current()) return;
          final now = switch (state) {
            ProgramState.starting => LocalStep.starting,
            ProgramState.migrating => LocalStep.migrating,
            ProgramState.waiting => LocalStep.keyStore,
            ProgramState.ready => null,
          };
          if (now != null) _show(now);
        },
      );
      if (!current()) {
        await running.stop();
        return null;
      }
      _running = running;
      try {
        final address = Uri(scheme: 'http', host: '127.0.0.1', port: await running.ready);
        _secret = secret;
        unawaited(
          running.ended.then((why) {
            if (running != _running || _disposed) return;
            _running = null;
            _show(LocalStep.failed, why: why);
            onEnded?.call();
          }),
        );
        return _address = address;
      } on ProgramEnded catch (error) {
        if (!current()) return null;
        if (running == _running) _running = null;
        // It gives back the port last, and the folder before.
        final most = switch (error.code) {
          'in_use' => 9,
          'port' => 3,
          _ => 0,
        };
        if (tries >= most) rethrow;
        await Future<void>.delayed(const Duration(seconds: 1));
        if (!current()) return null;
      }
    }
  }

  /// 32 bytes as text.
  static String _random() {
    final random = Random.secure();
    return [for (var i = 0; i < 32; i++) random.nextInt(256).toRadixString(16).padLeft(2, '0')].join();
  }

  /// A new session from the program that runs.
  Future<NewSession> session() async {
    final transport = Transport(_address!);
    try {
      return await transport.json(
        'POST',
        '/notenwart/api/v1/local/session',
        NewSession.fromJson,
        body: {'secret': _secret},
      );
    } finally {
      transport.close();
    }
  }

  /// An address that opens notenwart in the browser, signed in, once and soon.
  Future<Uri> browser(Transport transport) async {
    final path = await transport.json(
      'POST',
      '/notenwart/api/v1/local/browser',
      (json) => (json! as Map<String, Object?>)['path']! as String,
    );
    final address = transport.server.resolve(path);
    if (address.origin != transport.server.origin) throw const NoAnswer(Trouble.stranger, 'path');
    return address;
  }

  /// The music is there: nothing more to show.
  void arrived() => _show(null);

  void failed(Object why) => _show(LocalStep.failed, why: why);

  /// Stops whatever goes on, and ends the program. What is in the library stays.
  Future<void> close() async {
    _openings++;
    _show(null);
    await _end();
  }

  Future<void> _end() async {
    final running = _running;
    _running = null;
    _address = null;
    await running?.stop();
  }

  @override
  void dispose() {
    _disposed = true;
    _openings++;
    _silence?.cancel();
    unawaited(_end());
    super.dispose();
  }
}
