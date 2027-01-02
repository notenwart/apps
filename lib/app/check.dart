// SPDX-License-Identifier: MIT
// Whether the notenwart in this package runs on this computer. The release asks that of every package it has made, before anybody
// gets one. It is the packed app that tries it, as it would for a person, but with a folder and a key of its own for the
// time being: no library, login or key store is touched.

import 'dart:async';
import 'dart:io';

import '../api/sessions.dart';
import '../api/transport.dart';
import '../local/beside.dart';
import '../local/program.dart';

/// Starts the program, gets a session, asks for its state, and ends it: 0 if all of that worked and it is [version]. Says on the
/// standard error what did not.
Future<int> checkProgram(String version, {String? app, Duration patience = const Duration(seconds: 90)}) async {
  LocalProgram? running;
  Transport? transport;
  final root = await Directory.systemTemp.createTemp('notenwart-check-');
  try {
    final beside = ProgramBeside.find('notenwart', app: app) ?? (throw 'there is no program in this package');
    final data = await Directory('${root.path}${Platform.pathSeparator}data').create();
    final free = await ServerSocket.bind(InternetAddress.loopbackIPv4, 0);
    final port = free.port;
    await free.close();
    final program = running = await LocalProgram.start(
      beside.program.path,
      ['local', '--app', '--dir', data.path, '--port', '$port'],
      first: {'secret': '5e' * 32, 'key': '6b' * 32, 'name': 'Check', 'library': 'Check', 'language': 'en'},
      heard: (_) {},
    );
    await program.ready.timeout(patience);
    if (program.version != version) throw 'it is version ${program.version}, not $version';
    final address = Uri(scheme: 'http', host: '127.0.0.1', port: port);
    transport = Transport(address);
    final session = await transport.json(
      'POST',
      '/notenwart/api/v1/local/session',
      NewSession.fromJson,
      body: {'secret': '5e' * 32},
    );
    transport.close();
    transport = Transport(address, token: session.token);
    final state = await transport.json('GET', '/notenwart/api/v1/status', (json) => json! as Map<String, Object?>);
    if (state['local'] != true) throw 'it does not say that it is on this computer alone';
    await program.stop();
    final code = await program.exitCode;
    if (code != 0) throw 'it ended with $code';
    return 0;
  } on Object catch (error) {
    stderr.writeln('notenwart in this package: $error');
    return 1;
  } finally {
    transport?.close();
    await running?.stop();
    try {
      await root.delete(recursive: true);
    } on FileSystemException {
      // Windows holds on to files for a moment after a program's end. The folder is a temporary one.
    }
    await stderr.flush();
  }
}
