// SPDX-License-Identifier: MIT
// notenwart on this computer: the app fetches the program, starts it, gets a session from it, and ends it. What it says and what it
// is asked beyond the open API is in README.md, "On this computer".

import 'dart:async';
import 'dart:io';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:kernoid_shell/kernoid_shell.dart' show KeyStore;

import '../api/sessions.dart';
import '../api/transport.dart';
import '../local/install.dart';
import '../local/program.dart';
import '../local/release.g.dart';

/// What is being done before the music of this computer is there.
enum LocalStep { fetching, starting, migrating, keyStore, failed }

class LocalMusic extends ChangeNotifier {
  LocalMusic(
    Directory root, {
    Release release = notenwartRelease,
    this.program,
    this.port = defaultPort,
    this.slowAfter = const Duration(seconds: 10),
    Duration patience = const Duration(seconds: 60),
  }) : data = Directory(_join(root.path, 'local', 'data')),
       _installer = Installer(release, Directory(_join(root.path, 'local', 'program')), patience: patience);

  /// notenwart on this computer where the app can have it: on a desktop for which there is a program.
  /// `--dart-define=NOTENWART_PROGRAM=…` names one that is here already, for whoever works on either of the two.
  static LocalMusic? here(Directory root) {
    if (!Platform.isMacOS && !Platform.isWindows && !Platform.isLinux) return null;
    const program = String.fromEnvironment('NOTENWART_PROGRAM');
    if (program.isEmpty && notenwartRelease.archive == null) return null;
    return LocalMusic(
      root,
      program: program.isEmpty ? null : [program],
      port: const int.fromEnvironment('NOTENWART_PORT', defaultValue: defaultPort),
    );
  }

  /// Always the same, since the browser keeps what it knows of a notenwart by its address.
  static const defaultPort = 8049;

  static String _join(String first, String second, String third) => [first, second, third].join(Platform.pathSeparator);

  /// Where the library is. The app never deletes it.
  final Directory data;

  /// A program to start instead of the one of the release, with its first arguments.
  final List<String>? program;
  final int port;

  /// How long the program may say nothing before the page says that it takes long.
  final Duration slowAfter;
  final Installer _installer;

  /// What is going on; `null` if nothing is: it runs, or is not used.
  LocalStep? step;

  /// How much of the program has come, from 0 to 1.
  double share = 0;

  /// It has said nothing for a while.
  bool slow = false;

  /// Why it [LocalStep.failed]: [NotInstalled], [ProgramEnded], or what went wrong while asking for a session.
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

  String get version => _installer.release.version;

  /// How large what is fetched is, in bytes; `null` if nothing has to be.
  int? get size => program == null ? _installer.release.archive?.size : null;

  /// Whether the program has to be fetched first.
  Future<bool> needed() async => program == null && await _installer.installed() == null;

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

  /// Fetches the program if need be, starts it, and gets a session: where it answers, and who one is there. `null` if it did not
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
      final command = program ?? [(await _program(current)).path];
      if (!current()) return null;
      _show(LocalStep.starting);
      await data.create(recursive: true);
      final address = await _start(command, key: key, name: _name, language: language, current: current);
      if (address == null || !current()) return null;
      final session = await this.session();
      if (!current()) return null;
      if (program == null && await _installer.installed() != null) await _installer.removeOthers();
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

  Future<File> _program(bool Function() current) async {
    if (await _installer.installed() case final program?) return program;
    share = 0;
    _show(LocalStep.fetching);
    try {
      return await _installer.install(
        progress: (part) {
          // Not for every piece: a hundred steps are enough to look at.
          if (!current() || part - share < 0.01 && part < 1) return;
          share = part;
          _tell();
        },
      );
    } on NotInstalled catch (error) {
      // Without a connection the one from before goes on; whoever stands on a stage needs their music, not the newest program.
      if (error.why == InstallTrouble.stopped || error.why == InstallTrouble.wrong) rethrow;
      return await _installer.earlier() ?? (throw error);
    }
  }

  Future<Uri?> _start(
    List<String> command, {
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
        command.first,
        [...command.skip(1), 'local', '--app', '--dir', data.path, '--port', '$port'],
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
    _installer.stop();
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
    _installer.stop();
    unawaited(_end());
    super.dispose();
  }
}
