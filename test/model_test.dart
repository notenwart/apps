// SPDX-License-Identifier: MIT
import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:kernoid_shell/kernoid_shell.dart' show KeyStore;
import 'package:notenwart/api/transport.dart';
import 'package:notenwart/app/login.dart';
import 'package:notenwart/app/model.dart';

import 'support.dart';

class _Locked implements KeyStore {
  @override
  Future<String?> read({required String key}) => throw StateError('locked');
  @override
  Future<void> write({required String key, required String value}) => throw StateError('locked');
  @override
  Future<void> delete({required String key}) => throw StateError('locked');
}

void main() {
  late FakeServer server;
  late Directory root;
  late AppModel model;
  setUp(() async {
    KeyStore.instance = KeyStore.memory();
    server = await FakeServer.start();
    root = Directory.systemTemp.createTempSync('notenwart-test-');
    model = AppModel(root);
    await model.start();
  });
  tearDown(() async {
    model.dispose();
    await server.close();
    if (root.existsSync()) root.deleteSync(recursive: true);
  });

  Future<bool> signIn({String who = 'tim', String password = 'right', Future<String?> Function(bool)? code}) =>
      model.signIn(
        server: server.url,
        address: '$who@band.example',
        password: password,
        askCode: code ?? (_) async => fail('asked for a code'),
      );
  Future<void> keepBand() => model.keep(model.music!.first, true);
  Future<AppModel> restart() async {
    model.dispose();
    model = AppModel(root);
    await model.start();
    return model;
  }

  test('signs in, shows the music, and keeps the session in the key store alone', () async {
    expect(model.login, isNull);
    expect(await signIn(), isTrue);
    await model.refresh();
    expect(model.library, 'Notenschrank');
    expect(model.music!.map((one) => one.ensemble.name), ['Blaskapelle', 'Chor']);
    expect(server.signedInWith!['lifetime_seconds'], 30 * 24 * 3600);
    await keepBand();
    final token = server.sessions.keys.single;
    for (final file in root.listSync(recursive: true).whereType<File>()) {
      expect(file.readAsStringSync(), isNot(contains(token)), reason: file.path);
    }
    await restart();
    expect(model.login!.token, token);
  });

  test('a wrong password signs nobody in', () async {
    await expectLater(signIn(password: 'wrong'), throwsA(isA<Refused>()));
    expect(model.login, isNull);
    expect(await Login.read(), isNull);
  });

  test('sends no password to a server that is no notenwart', () async {
    server.instead = (request) => FakeServer.say(request, 200, {'hello': 'world'});
    await expectLater(signIn(), throwsA(isA<NoAnswer>()));
    expect(server.asked, ['GET /notenwart/api/v1/status']);
  });

  test('asks for the second factor until it is right, and ends the session if somebody gives up', () async {
    server.factors = {'needed': true, 'totp': true, 'passkeys': 1, 'recovery_codes_left': 0};
    final asked = <bool>[];
    expect(
      await signIn(
        code: (wrong) async {
          asked.add(wrong);
          return wrong ? '123 456' : '000000';
        },
      ),
      isTrue,
    );
    expect(asked, [false, true]);
    await model.signOut();
    expect(await signIn(code: (_) async => null), isFalse);
    expect(server.sessions, isEmpty);
    expect(model.login, isNull);
  });

  test('says no to accounts with nothing but a passkey, and leaves no session behind', () async {
    server.factors = {'needed': true, 'totp': false, 'passkeys': 1, 'recovery_codes_left': 0};
    await expectLater(signIn(), throwsA(isA<SignInStopped>().having((e) => e.why, 'why', Unfit.passkey)));
    server.factors = {'needed': true, 'totp': false, 'passkeys': 0, 'recovery_codes_left': 0};
    await expectLater(signIn(), throwsA(isA<SignInStopped>().having((e) => e.why, 'why', Unfit.setUp)));
    expect(server.sessions, isEmpty);
    expect(await Login.read(), isNull);
  });

  test('without the key store nobody is signed in', () async {
    KeyStore.instance = _Locked();
    await expectLater(signIn(), throwsA(isA<SignInStopped>().having((e) => e.why, 'why', Unfit.keyStore)));
    expect(server.sessions, isEmpty);
  });

  test('a key store that does not open at the start costs nobody their parts', () async {
    await signIn();
    await model.refresh();
    await keepBand();
    final open = KeyStore.instance;
    KeyStore.instance = _Locked();
    await restart();
    expect(model.farewell, Farewell.locked);
    expect(pdfs(root), hasLength(2));
    KeyStore.instance = open;
    await model.start();
    expect(model.login, isNotNull);
  });

  test('opens what is kept without a connection, and nothing else', () async {
    await signIn();
    await model.refresh();
    await keepBand();
    await server.close();
    await restart();
    await model.refresh();
    expect(model.offline!.trouble, Trouble.unreachable);
    final music = model.music!.single;
    expect(music.ensemble.name, 'Blaskapelle');
    final kept = music.works.first.parts.single;
    expect(model.canOpen(kept), isTrue);
    expect(File((await model.open(kept)).path).readAsStringSync(), '%PDF $march');
    final other = read(someMusic()).last.works.single.parts.single;
    expect(model.canOpen(other), isFalse);
    await expectLater(model.open(other), throwsA(isA<NoAnswer>()));
    expect(pdfs(root), hasLength(2));
  });

  test('a part that is only looked at is gone when it is closed', () async {
    await signIn();
    await model.refresh();
    final part = await model.open(model.music!.first.works.first.parts.single);
    expect(pdfs(root), hasLength(1));
    await part.close();
    expect(pdfs(root), isEmpty);
  });

  test('parts go with the access: from an ensemble, and from the library', () async {
    await signIn();
    await model.refresh();
    await keepBand();
    server.music = [someMusic().last];
    await model.refresh();
    expect(pdfs(root), isEmpty);
    server.music = someMusic();
    await model.refresh();
    expect(pdfs(root), hasLength(2));
    server.inLibrary = false;
    await model.refresh();
    expect(model.outside, isTrue);
    expect(pdfs(root), isEmpty);
  });

  test('when the server ends the session the parts go; signing in again brings them back', () async {
    await signIn();
    await model.refresh();
    await keepBand();
    server.sessions.clear();
    await model.refresh();
    expect(model.login, isNull);
    expect(model.farewell, Farewell.ended);
    expect(pdfs(root), isEmpty);
    expect((await Login.read())!.token, isNull);
    await restart();
    expect(model.before!.address, 'tim@band.example');
    await signIn();
    expect(server.signedInWith!['device_token'], 'device');
    await model.refresh();
    expect(pdfs(root), hasLength(2));
  });

  test('an answer of somebody else on the way does not cost the parts', () async {
    await signIn();
    await model.refresh();
    await keepBand();
    for (final instead in <Future<void> Function(HttpRequest)>[
      (request) => request.response.redirect(Uri.parse('https://portal.example.org')),
      (request) => FakeServer.say(request, 401, {'error': 'pay first'}),
      (request) => FakeServer.say(request, 502, null),
      (request) => FakeServer.say(request, 200, <Object?>[]),
    ]) {
      server.instead = instead;
      await model.refresh();
      expect(model.login, isNotNull);
      expect(model.offline, isNotNull);
      expect(pdfs(root), hasLength(2));
    }
  });

  test('signing out leaves nothing, also while parts are being fetched', () async {
    await signIn();
    await model.refresh();
    final go = Completer<void>();
    server.beforeFile = go.future;
    final keeping = keepBand();
    while (!server.asked.any((one) => one.endsWith('/file'))) {
      await Future<void>.delayed(const Duration(milliseconds: 5));
    }
    final leaving = model.signOut();
    go.complete();
    await leaving;
    await keeping;
    expect(model.login, isNull);
    expect(model.farewell, isNull);
    expect(server.sessions, isEmpty);
    expect(await Login.read(), isNull);
    expect(Directory('${root.path}/accounts').listSync(), isEmpty);
  });

  test('says so if the server does not hear of signing out', () async {
    await signIn();
    await model.refresh();
    await keepBand();
    await server.close();
    await model.signOut();
    expect(model.farewell, Farewell.notTold);
    expect(Directory('${root.path}/accounts').listSync(), isEmpty);
    expect(await Login.read(), isNull);
  });

  test('signing in anew keeps the parts, another account does not get them', () async {
    await signIn();
    await model.refresh();
    await keepBand();
    final files = server.asked.where((one) => one.endsWith('/file')).length;
    await signIn();
    await model.refresh();
    expect(pdfs(root), hasLength(2));
    expect(server.asked.where((one) => one.endsWith('/file')).length, files);
    await signIn(who: 'hana');
    await model.refresh();
    expect(model.kept, isEmpty);
    expect(pdfs(root), isEmpty);
  });

  test('a part that is not ready yet is left for later', () async {
    server.notReady.add(march);
    await signIn();
    await model.refresh();
    await keepBand();
    expect(pdfs(root), hasLength(1));
    expect(model.fetching, isNull);
    server.notReady.clear();
    await model.refresh();
    expect(pdfs(root), hasLength(2));
  });
}
