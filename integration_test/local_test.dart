// SPDX-License-Identifier: MIT
// notenwart on this computer in the real app, from the first start to the next: fetched, started, played from, and left.
//
//   dart compile exe test/fake_notenwart.dart -o build/notenwart
//   flutter test integration_test/local_test.dart -d macos --dart-define=NOTENWART_TEST=true \
//     --dart-define=NOTENWART_PROGRAM=$PWD/build/notenwart
//
// Never without NOTENWART_TEST: it takes the login and the key of the library from the key store.
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:crypto/crypto.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:kernoid_bridge/kernoid_bridge.dart';
import 'package:kernoid_shell/app/appearance.dart';
import 'package:kernoid_shell/kernoid_shell.dart' show KeyStore;
import 'package:notenwart/app/app.dart';
import 'package:notenwart/app/local.dart';
import 'package:notenwart/app/login.dart';
import 'package:notenwart/app/model.dart';
import 'package:notenwart/local/install.dart';
import 'package:notenwart/pages/manage.dart';

const _program = String.fromEnvironment('NOTENWART_PROGRAM');

/// A work with a part of one page, played by a band.
Future<void> _add(Uri server, String token) async {
  Future<Object?> ask(String path, Object body) async {
    final client = HttpClient();
    final request = await client.postUrl(server.resolve('/notenwart/api/v1$path'));
    request.headers.set('authorization', 'Bearer $token');
    request.headers.contentType = body is List<int> ? ContentType('application', 'pdf') : ContentType.json;
    request.add(body is List<int> ? body : utf8.encode(jsonEncode(body)));
    final answer = await request.close();
    final said = await utf8.decodeStream(answer);
    client.close();
    if (answer.statusCode >= 300) fail('$path: ${answer.statusCode} $said');
    return said.isEmpty ? null : jsonDecode(said);
  }

  String id(Object? made) => (made! as Map)['id'] as String;
  final work = id(await ask('/works', {'title': 'March'}));
  final source = id(await ask('/works/$work/sources?name=march.pdf', _pdf()));
  final instrument = await () async {
    final client = HttpClient();
    final request = await client.getUrl(server.resolve('/notenwart/api/v1/instruments'));
    request.headers.set('authorization', 'Bearer $token');
    final all = jsonDecode(await utf8.decodeStream(await request.close())) as List;
    client.close();
    return id(all.first);
  }();
  await ask('/works/$work/parts', {
    'source': source,
    'label': 'Horn 1',
    'instrument': instrument,
    'number': 1,
    'pages': [1],
  });
  final band = id(await ask('/ensembles', {'name': 'Band'}));
  await ask('/ensembles/$band/works', {
    'works': [work],
  });
}

/// One page with five lines on it.
List<int> _pdf() {
  final lines = [for (var i = 0; i < 5; i++) '50 ${700 - i * 10} 495 1 re f'].join(' ');
  final objects = [
    '<</Type/Catalog/Pages 2 0 R>>',
    '<</Type/Pages/Kids[3 0 R]/Count 1>>',
    '<</Type/Page/Parent 2 0 R/MediaBox[0 0 595 842]/Contents 4 0 R/Resources<<>>>>',
    '<</Length ${lines.length}>>stream\n$lines\nendstream',
  ];
  final out = StringBuffer('%PDF-1.4\n');
  final places = <int>[];
  for (final (i, one) in objects.indexed) {
    places.add(out.length);
    out.write('${i + 1} 0 obj$one endobj\n');
  }
  final table = out.length;
  out.write('xref\n0 5\n0000000000 65535 f \n');
  for (final place in places) {
    out.write('${'$place'.padLeft(10, '0')} 00000 n \n');
  }
  out.write('trailer<</Size 5/Root 1 0 R>>\nstartxref\n$table\n%%EOF\n');
  return ascii.encode('$out');
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  if (!const bool.fromEnvironment('NOTENWART_TEST') || _program.isEmpty) {
    throw StateError('NOTENWART_TEST and NOTENWART_PROGRAM have to be set');
  }

  testWidgets('notenwart on this computer', (tester) async {
    await loadKernoid(library: 'notenwart_bridge');
    await Appearance.load();
    await Login.forget();
    await KeyStore.instance.delete(key: 'notenwart.library.test');
    final root = Directory.systemTemp.createTempSync('notenwart-local-');
    final pictures = Directory('${root.path}/pictures')..createSync();
    // ignore: avoid_print
    print('pictures: ${pictures.path}');

    Finder key(String name) => find.byKey(ValueKey(name));
    Future<void> until(Finder finder) async {
      for (var i = 0; i < 300 && finder.evaluate().isEmpty; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(finder, findsWidgets);
    }

    Future<void> picture(String name) async {
      for (var i = 0; i < 12; i++) {
        await tester.pump(const Duration(milliseconds: 40));
      }
      final boundary = tester.renderObject<RenderRepaintBoundary>(find.byKey(NotenwartApp.screen));
      final png = await (await boundary.toImage()).toByteData(format: ui.ImageByteFormat.png);
      File('${pictures.path}/$name.png').writeAsBytesSync(png!.buffer.asUint8List());
    }

    // The release, from this computer: slowly, and the first time not to its end.
    final made = Directory('${root.path}/made/notenwart-0.3.0-test')..createSync(recursive: true);
    final suffix = Platform.isWindows ? '.exe' : '';
    File(_program).copySync('${made.path}/notenwart$suffix');
    final packed = '${root.path}/notenwart-0.3.0-test.tar.gz';
    await Process.run('tar', ['-czf', packed, '-C', made.parent.path, 'notenwart-0.3.0-test']);
    final archive = File(packed).readAsBytesSync();
    final github = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    var whole = false;
    github.listen((request) async {
      request.response.contentLength = archive.length;
      for (var at = 0; at < archive.length; at += archive.length ~/ 10) {
        if (!whole && at > archive.length ~/ 2) {
          // Less than it said: Dart's server then cuts the connection.
          return request.response.close().then<void>((_) {}, onError: (_) {});
        }
        request.response.add(archive.sublist(at, (at + archive.length ~/ 10).clamp(0, archive.length)));
        await request.response.flush();
        await Future<void>.delayed(const Duration(milliseconds: 150));
      }
      await request.response.close();
    });
    final one = (file: 'notenwart-0.3.0-test.tar.gz', sha256: '${sha256.convert(archive)}', size: archive.length);
    final free = await ServerSocket.bind(InternetAddress.loopbackIPv4, 0);
    final port = free.port;
    await free.close();
    AppModel make() => AppModel(
      root,
      local: LocalMusic(
        root,
        port: port,
        release: Release(
          program: 'notenwart',
          version: '0.3.0',
          from: 'http://127.0.0.1:${github.port}/',
          archives: {'macos-arm64': one, 'linux-x64': one, 'linux-arm64': one, 'windows-x64': one},
        ),
      ),
    );
    final opened = <Uri>[];
    openInBrowser = (address) async {
      opened.add(address);
      return true;
    };

    var model = make();
    await tester.pumpWidget(NotenwartApp(model: model));
    await model.start();
    await until(key('this-computer'));
    await picture('1-choice');
    await tester.enterText(key('name'), 'Tim');
    await tester.pump();
    await tester.tap(key('this-computer'));
    await until(find.byWidgetPredicate((_) => (model.local!.share) > 0.2));
    await picture('2-fetching');
    await until(key('local-failed'));
    await picture('3-broken-off');
    whole = true;
    await tester.tap(key('local-again'));
    await until(key('manage'));
    await picture('4-music');
    await tester.tap(key('manage'));
    for (var i = 0; i < 50 && opened.isEmpty; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(opened.single.port, port);

    final part = find.byWidgetPredicate((w) => w.key is ValueKey<String> && '${w.key}'.contains('part-'));
    await until(find.byWidgetPredicate((_) => model.music != null));
    if (model.music!.isEmpty) {
      // A notenwart, whose library is empty at first: what somebody would do in the browser.
      await tester.runAsync(() => _add(model.login!.server, model.login!.token!));
      await picture('4-empty');
      await tester.tap(key('refresh'));
    }
    await until(part);
    await tester.tap(part.first);
    await until(key('page-0'));
    await picture('5-playing');

    // Ended, and started again: nobody is asked anything.
    await tester.pumpWidget(const SizedBox());
    await model.local!.close();
    model.dispose();
    model = make();
    await tester.pumpWidget(NotenwartApp(model: model));
    await model.start();
    await until(key('manage'));
    await tester.tap(key('account'));
    await until(key('leave-computer'));
    await picture('6-account');
    await model.leaveThisComputer();
    await until(key('this-computer'));
    await picture('7-again');
    expect(key('name'), findsNothing);

    await tester.pumpWidget(const SizedBox());
    model.dispose();
    await KeyStore.instance.delete(key: 'notenwart.library.test');
    await github.close(force: true);
  }, timeout: const Timeout(Duration(minutes: 3)));
}
