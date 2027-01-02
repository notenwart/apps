// SPDX-License-Identifier: MIT
// A program that runs for the app and ends with it. The two talk in lines of JSON: the app says one on the program's standard
// input and holds it open – its end, also when the app is killed, tells the program to stop. The program says on its standard
// output what it is doing. Nothing here knows which program it is, so that kernoid's kit can take it over.

import 'dart:async';
import 'dart:convert';
import 'dart:io';

/// What a program says it is doing.
enum ProgramState {
  starting,

  /// It takes over what an earlier version kept.
  migrating,

  /// It waits for the system's key store, which may be asking the person.
  waiting,
  ready,
}

/// The program ended, or could not begin.
class ProgramEnded implements Exception {
  const ProgramEnded(this.code, [this.about]);

  /// Its own word for the reason – `port`, `in_use`, `key_store` … –, or `start` if the system did not start it, and `ended` if it
  /// said nothing.
  final String code;

  /// For whoever looks into it.
  final String? about;

  @override
  String toString() => 'ProgramEnded: $code${about == null ? '' : ' ($about)'}';
}

class LocalProgram {
  LocalProgram._(this._process, this._heard) {
    _process.stdout.transform(const Utf8Decoder(allowMalformed: true)).transform(const LineSplitter()).listen(_line);
    // Read all the time, or the program stops once nobody takes what it says.
    _process.stderr.transform(const Utf8Decoder(allowMalformed: true)).listen((said) {
      final all = _said + said;
      _said = all.length > _longest ? all.substring(all.length - _longest) : all;
    });
    _ready.future.ignore();
    unawaited(
      _process.exitCode.then((code) async {
        // Its last words may still be on the way.
        await Future<void>.delayed(const Duration(milliseconds: 100));
        final why = _failed ?? ProgramEnded('ended', _said.trim().isEmpty ? 'exit code $code' : _said.trim());
        if (!_ready.isCompleted) _ready.completeError(why);
        _ended.complete(why);
      }),
    );
  }

  /// Starts a program and says [first] to it. [heard] is told whenever it says what it is doing. Throws [ProgramEnded].
  static Future<LocalProgram> start(
    String program,
    List<String> arguments, {
    required Map<String, Object?> first,
    required void Function(ProgramState state) heard,
  }) async {
    final Process process;
    try {
      process = await Process.start(program, arguments);
    } on ProcessException catch (error) {
      throw ProgramEnded('start', error.message);
    }
    // One that ended already does not listen; why it ended is said elsewhere.
    process.stdin.done.ignore();
    process.stdin.writeln(jsonEncode(first));
    process.stdin.flush().ignore();
    return LocalProgram._(process, heard);
  }

  static const _longest = 4000;

  final Process _process;
  final void Function(ProgramState state) _heard;
  final _ready = Completer<int>();
  final _ended = Completer<ProgramEnded>();
  ProgramEnded? _failed;
  String _said = '';

  /// The port it answers at, once it does. Throws [ProgramEnded] if it ends before.
  Future<int> get ready => _ready.future;

  /// What it says its version is, once it is ready.
  String? version;

  /// 0 if it ended in order.
  Future<int> get exitCode => _process.exitCode;

  /// Comes when it has ended, whoever wanted that.
  Future<ProgramEnded> get ended => _ended.future;

  void _line(String line) {
    final Object? said;
    try {
      said = jsonDecode(line);
    } on FormatException {
      return;
    }
    switch (said) {
      case {'state': 'ready', 'port': final int port}:
        if (_ready.isCompleted) return;
        if (said['version'] case final String its) version = its;
        _ready.complete(port);
        _heard(ProgramState.ready);
      case {'state': 'failed', 'code': final String code}:
        _failed = ProgramEnded(code, switch (said['message']) {
          final String message => message,
          _ => null,
        });
      case {'state': final String state}:
        if (ProgramState.values.asNameMap()[state] case final state? when state != ProgramState.ready) _heard(state);
    }
  }

  /// Tells it to stop, and waits until it has. One that does not within [patience] is ended.
  Future<void> stop({Duration patience = const Duration(seconds: 15)}) async {
    _process.stdin.close().ignore();
    await ended.timeout(
      patience,
      onTimeout: () {
        _process.kill(ProcessSignal.sigkill);
        return ended;
      },
    );
  }
}
