// SPDX-License-Identifier: MIT
// Runs integration_test/app_test.dart against a notenwart that `scripts/rehearse.py` of notenwart/notenwart filled with
// people and music that do not exist:
//
//   dart run tool/try.dart <address> <state.json> [device]
import 'dart:convert';
import 'dart:io';

Future<void> main(List<String> arguments) async {
  if (arguments.length < 2) {
    stderr.writeln('usage: dart run tool/try.dart <address> <state.json> [device]');
    exit(64);
  }
  final [server, file, ...more] = arguments;
  final state = jsonDecode(File(file).readAsStringSync()) as Map<String, dynamic>;
  Map<String, Object?> person(String name) => {
    'address': state['addresses'][name],
    'password': state['passwords'][name],
  };
  final settings = {
    'server': server,
    ...person('tim'),
    'manager': person('ada'),
    'member': '/notenwart/api/v1/ensembles/${state['band']}/members/${state['accounts']['tim']}',
    'membership': {
      'leads': false,
      'plays': [
        {'instrument': state['instruments']['Trompete'], 'number': 1},
      ],
    },
  };
  final flutter = await Process.start('flutter', [
    'test',
    'integration_test/app_test.dart',
    '-d',
    more.firstOrNull ?? Platform.operatingSystem,
    '--dart-define=NOTENWART_TEST=true',
    '--dart-define=SETTINGS=${base64Encode(utf8.encode(jsonEncode(settings)))}',
  ], mode: ProcessStartMode.inheritStdio);
  exitCode = await flutter.exitCode;
}
