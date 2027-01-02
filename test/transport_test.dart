// SPDX-License-Identifier: MIT
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:notenwart/api/transport.dart';
import 'package:notenwart/app/sealed.dart';

import 'support.dart';

void main() {
  late FakeServer server;
  late Transport transport;
  setUp(() async {
    server = await FakeServer.start();
    transport = Transport(server.url, token: 'ks1.secret');
  });
  tearDown(() async {
    transport.close();
    await server.close();
  });

  Future<Object?> ask() => transport.json('GET', '/x', (json) => json);
  Matcher trouble(Trouble trouble) => throwsA(isA<NoAnswer>().having((e) => e.trouble, 'trouble', trouble));

  test('sends the session', () async {
    String? sent;
    server.instead = (request) {
      sent = request.headers.value('authorization');
      return FakeServer.say(request, 200, {'a': 1});
    };
    expect(await ask(), {'a': 1});
    expect(sent, 'Bearer ks1.secret');
  });

  test('does not follow to another address', () async {
    final other = await FakeServer.start();
    addTearDown(other.close);
    server.instead = (request) => request.response.redirect(other.url);
    await expectLater(ask(), trouble(Trouble.moved));
    expect(other.asked, isEmpty);
  });

  test('a page of HTML is no answer of notenwart, whatever its status', () async {
    for (final status in [200, 401, 403, 404]) {
      server.instead = (request) {
        request.response
          ..statusCode = status
          ..headers.contentType = ContentType.html
          ..write('<h1>Welcome to our network</h1>');
        return request.response.close();
      };
      await expectLater(ask(), trouble(Trouble.stranger), reason: '$status');
    }
  });

  test('tells a no from a server in trouble', () async {
    server.instead = (request) => FakeServer.refuse(request, 401, 'unauthenticated');
    await expectLater(ask(), throwsA(isA<Refused>().having((e) => e.signedOut, 'signedOut', isTrue)));
    server.instead = (request) => FakeServer.say(request, 401, {'error': 'who knows'});
    await expectLater(ask(), throwsA(isA<Refused>().having((e) => e.signedOut, 'signedOut', isFalse)));
    server.instead = (request) => FakeServer.say(request, 503, {'code': 'down'});
    await expectLater(ask(), trouble(Trouble.broken));
  });

  test('nobody there', () async {
    await server.close();
    await expectLater(ask(), trouble(Trouble.unreachable));
  });

  test('closed, as by signing out in the middle of something, there is no answer either', () async {
    transport.close();
    await expectLater(ask(), trouble(Trouble.unreachable));
  });

  test('leaves nothing of a file that did not come whole', () async {
    final folder = Directory.systemTemp.createTempSync('notenwart-test-');
    addTearDown(() => folder.deleteSync(recursive: true));
    final file = SealedFile(File('${folder.path}/a.sealed'), about: 'a', key: 'key');
    server.instead = (request) async {
      request.response.headers.contentType = ContentType('application', 'pdf');
      request.response.contentLength = 1000;
      final socket = await request.response.detachSocket();
      socket.write('%PDF');
      await socket.flush();
      socket.destroy();
    };
    await expectLater(
      transport.file('GET', '/f', media: 'application/pdf', to: () => FakeSealing().create(file)),
      trouble(Trouble.unreachable),
    );
    expect(file.file.existsSync(), isFalse);
  });
}
