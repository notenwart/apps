// SPDX-License-Identifier: MIT
// Stands in for `notenwart local` until there is one, and in tests: the same words on its input and output, the same two
// questions beyond the open API, and one part to play. What is asked of it comes in NOTENWART_FAKE:
//
//   silent | key_store | migrating   waits there for good
//   failed:<word>                    ends with that reason
//   crash                            ends without one
//   deaf                             does not stop when told
//
//   dart compile exe test/fake_notenwart.dart -o build/notenwart
//   flutter run -d macos --dart-define=NOTENWART_PROGRAM=$PWD/build/notenwart
import 'dart:async';
import 'dart:convert';
import 'dart:io';

const _person = '01900000-0000-7000-8000-000000000001';
const _part = '01900000-0000-7000-8000-0000000000a1';

Future<void> say(Map<String, Object?> what) async {
  stdout.writeln(jsonEncode(what));
  await stdout.flush();
}

Future<void> main(List<String> arguments) async {
  if (arguments case ['parent', final program, ...final rest]) {
    // Stands in for the app instead, for a test that kills it: starts the program as the app does, and stays.
    final child = await Process.start(program, rest);
    child.stdin.writeln(jsonEncode({'secret': 'x', 'key': 'y'}));
    await stdout.addStream(child.stdout);
    return;
  }
  String after(String name) => arguments[arguments.indexOf(name) + 1];
  final folder = Directory(after('--dir'));
  final wish = Platform.environment['NOTENWART_FAKE'] ?? File('${folder.parent.path}/wish').readIfThere() ?? '';
  final first = Completer<Map<String, Object?>>();
  stdin
      .transform(utf8.decoder)
      .transform(const LineSplitter())
      .listen(
        (line) => first.complete(jsonDecode(line) as Map<String, Object?>),
        onDone: () {
          if (wish != 'deaf') exit(0);
        },
      );
  final said = await first.future;
  File('${folder.parent.path}/starts').writeAsStringSync('${jsonEncode(said)}\n', mode: FileMode.append);
  // As the real one.
  if (!const ['en', 'de', 'pl'].contains(said['language'] ?? 'en')) {
    await say({'state': 'failed', 'code': 'other', 'message': '`language` has to be en, de or pl'});
    exit(1);
  }
  stdout.writeln('not JSON');
  await say({'state': 'starting'});
  switch (wish) {
    case 'silent':
      return Completer<void>().future;
    case 'key_store':
      await say({'state': 'waiting', 'for': 'key_store'});
      return Completer<void>().future;
    case 'migrating':
      await say({'state': 'migrating'});
      return Completer<void>().future;
    case 'crash':
      stderr.writeln('something broke');
      await stderr.flush();
      exit(101);
    case final wish when wish.startsWith('failed:'):
      await say({'state': 'failed', 'code': wish.substring(7), 'message': 'as asked'});
      exit(1);
  }
  final HttpServer server;
  try {
    server = await HttpServer.bind(InternetAddress.loopbackIPv4, int.parse(after('--port')));
  } on SocketException catch (error) {
    await say({'state': 'failed', 'code': 'port', 'message': error.message});
    exit(1);
  }
  // As the real one: another key does not open what is there.
  final key = File('${folder.path}/key');
  if (key.readIfThere() case final kept? when kept != said['key']) {
    await say({'state': 'failed', 'code': 'key', 'message': ''});
    exit(1);
  }
  key.writeAsStringSync(said['key']! as String);
  final name = File('${folder.path}/name');
  if (said['name'] case final String given when !name.existsSync()) name.writeAsStringSync(given);
  await say({'state': 'ready', 'port': server.port, 'version': '0.3.0'});
  await for (final request in server) {
    unawaited(_answer(request, said['secret']! as String, name.readIfThere() ?? '?'));
  }
}

extension on File {
  String? readIfThere() => existsSync() ? readAsStringSync().trim() : null;
}

final _sessions = <String>{};
final _links = <String>{};

Future<void> _answer(HttpRequest request, String secret, String name) async {
  final answer = request.response;
  void json(Object? what, [int status = 200]) {
    answer
      ..statusCode = status
      ..headers.contentType = ContentType.json
      ..write(jsonEncode(what));
  }

  final path = request.uri.path;
  final body = await utf8.decodeStream(request);
  final token = request.headers.value('authorization')?.replaceFirst('Bearer ', '');
  if (path == '/notenwart/api/v1/local/session') {
    if ((jsonDecode(body) as Map)['secret'] != secret) {
      json({'code': 'secret', 'message': ''}, 403);
    } else {
      final token = 'ks1.${DateTime.now().microsecondsSinceEpoch}';
      _sessions.add(token);
      json({
        'token': token,
        'expires_at': DateTime.now().add(const Duration(days: 30)).toUtc().toIso8601String(),
        'account': {'id': _person, 'address': 'me@localhost', 'display_name': name},
      }, 201);
    }
  } else if (path == '/web') {
    answer
      ..headers.contentType = ContentType.html
      ..write('<h1>notenwart</h1>');
  } else if (path == '/forget') {
    // For a test: every session is over.
    _sessions.clear();
    json(null);
  } else if (path == '/crash') {
    exit(3);
  } else if (!_sessions.contains(token)) {
    json({'type': 'urn:kernoid:problem:unauthenticated', 'status': 401}, 401);
  } else if (path == '/notenwart/api/v1/local/browser') {
    final code = '${_links.length + 1}';
    _links.add(code);
    json({'path': '/web#enter=$code'});
  } else if (path == '/notenwart/api/v1/status') {
    json({
      'account': {'id': _person, 'address': 'me@localhost', 'name': name},
      'ai': false,
      'local': true,
      'largest_upload': 1,
      'may_set_up': false,
      'set_up': true,
      'library': {'name': name, 'language': 'en', 'logo': null, 'pictures': false, 'role': 'admin'},
    });
  } else if (path == '/notenwart/api/v1/music') {
    json([
      {
        'ensemble': {
          'id': '01900000-0000-7000-8000-00000000000a',
          'name': 'Mine',
          'description': null,
          'symbol': null,
          'colour': null,
          'logo': null,
          'leads': true,
          'manages': true,
          'members': 1,
          'works': 1,
        },
        'programmes': <Object?>[],
        'works': [
          {
            'id': _part,
            'title': 'March',
            'composer': 'Nobody',
            'arranger': null,
            'parts': [
              {'id': _part, 'label': 'Trumpet', 'pages': 1, 'updated_at': '2026-12-01T10:00:00Z', 'marked_at': null},
            ],
          },
        ],
      },
    ]);
  } else if (path == '/notenwart/api/v1/parts/$_part/file') {
    answer.headers.contentType = ContentType('application', 'pdf');
    answer.write(
      '%PDF-1.4\n1 0 obj<</Type/Catalog/Pages 2 0 R>>endobj\n2 0 obj<</Type/Pages/Kids[3 0 R]/Count 1>>endobj\n'
      '3 0 obj<</Type/Page/Parent 2 0 R/MediaBox[0 0 595 842]>>endobj\ntrailer<</Root 1 0 R>>\n%%EOF',
    );
  } else if (path == '/v1/sessions/current') {
    _sessions.remove(token);
    answer.statusCode = 204;
  } else {
    json({'code': 'unknown', 'message': ''}, 404);
  }
  await answer.close();
}
