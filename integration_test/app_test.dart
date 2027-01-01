// SPDX-License-Identifier: MIT
// The app against a notenwart that runs: signing in, the lists, playing from a part, keeping parts, opening them without a
// connection, losing one's place in the ensemble, signing out. Fill a notenwart with its `scripts/rehearse.py` first, then:
//
//   dart run tool/try.dart <address> <state.json>
//
// which writes what the test needs to a file and starts it. Each page is saved as a picture of the app's window in the
// folder the test names.

import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:kernoid_bridge/kernoid_bridge.dart';
import 'package:kernoid_shell/app/appearance.dart';
import 'package:kernoid_ui/ui.dart';
import 'package:notenwart/api/api.g.dart';
import 'package:notenwart/app/app.dart';
import 'package:notenwart/app/login.dart';
import 'package:notenwart/app/markings.dart';
import 'package:notenwart/app/model.dart';
import 'package:notenwart/app/screen.dart';

/// What `tool/try.dart` prepared: the address, a member of an ensemble with their password, and who may take them out of it.
const _settings = String.fromEnvironment('SETTINGS');

/// Passes everything on to the server until it is [down], as a network does.
class Wire {
  Wire._(this._server, this._to);

  static Future<Wire> to(Uri server) async =>
      Wire._(await ServerSocket.bind(InternetAddress.loopbackIPv4, 0), server).._listen();

  final ServerSocket _server;
  final Uri _to;
  final _open = <Socket>{};
  bool down = false;

  int get port => _server.port;

  void _listen() => _server.listen((here) async {
    if (down) return here.destroy();
    final there = await Socket.connect(InternetAddress.loopbackIPv4, _to.port);
    _open.addAll([here, there]);
    unawaited(here.cast<List<int>>().pipe(there).catchError((_) {}));
    unawaited(there.cast<List<int>>().pipe(here).catchError((_) {}));
  });

  void cut() {
    down = true;
    for (final socket in _open) {
      socket.destroy();
    }
    _open.clear();
  }
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  final settings = jsonDecode(utf8.decode(base64Decode(_settings))) as Map<String, Object?>;
  final server = Uri.parse(settings['server']! as String);
  final pictures = Directory.systemTemp.createTempSync('notenwart-pictures-');
  // ignore: avoid_print
  print('pictures: ${pictures.path}');

  Future<void> settle(WidgetTester tester) async {
    // As while music is open: macOS puts an app that nobody sees to sleep, and the test with it.
    await PlayingScreen.stayOn(true);
    for (var i = 0; i < 12; i++) {
      await tester.pump(const Duration(milliseconds: 40));
    }
    // A player that was closed meanwhile has let go of it.
    await PlayingScreen.stayOn(true);
  }

  Future<void> picture(WidgetTester tester, String name) async {
    await settle(tester);
    final boundary = tester.renderObject<RenderRepaintBoundary>(find.byKey(NotenwartApp.screen));
    final image = await boundary.toImage(pixelRatio: 1.5);
    final png = await image.toByteData(format: ui.ImageByteFormat.png);
    File('${pictures.path}/$name.png').writeAsBytesSync(png!.buffer.asUint8List());
  }

  Future<void> until(WidgetTester tester, bool Function() done, String what) async {
    for (var i = 0; i < 200 && !done(); i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    if (!done()) await picture(tester, 'failed');
    expect(done(), isTrue, reason: what);
  }

  Finder key(String name) => find.byKey(ValueKey(name));
  Finder keyed(String start) =>
      find.byWidgetPredicate((w) => w.key is ValueKey<String> && (w.key! as ValueKey<String>).value.startsWith(start));
  bool shows(Finder finder) => finder.evaluate().isNotEmpty;

  // Somebody may be using the Mac meanwhile: an app that is not in front gets no keys, and Flutter drops those of a test.
  Future<void> press(WidgetTester tester, LogicalKeyboardKey key) async {
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();
    await tester.sendKeyEvent(key);
  }

  // On a phone the keyboard or the edge may cover what is tapped: it has to be within reach by scrolling.
  Future<void> tap(WidgetTester tester, Finder finder) async {
    for (var i = 0; i < 10; i++) {
      await tester.ensureVisible(finder);
      await settle(tester);
      if (shows(finder.hitTestable())) break;
    }
    await tester.tap(finder);
  }

  testWidgets('a member signs in, plays, keeps their parts, goes offline, loses them, signs out', (tester) async {
    await loadKernoid(library: 'notenwart_bridge');
    await Login.forget();
    final root = Directory.systemTemp.createTempSync('notenwart-app-');
    List<File> files(String path) => [
      for (final entry in root.listSync(recursive: true))
        if (entry is File && RegExp(path).hasMatch(entry.path)) entry,
    ];
    List<File> parts() => files(r'/(parts|open)/[0-9a-f-]{36}_');
    List<File> markings() => files(r'/markings/[0-9a-f-]{36}_');
    List<Stroke> strokes() => switch (find.byKey(const ValueKey('markings-0')).evaluate().firstOrNull?.widget) {
      CustomPaint(foregroundPainter: final MarkingsPainter painter) => painter.strokes,
      _ => const [],
    };
    // Neither a PDF nor a list: everything is sealed but the choice, which has ids alone.
    bool readable() => root.listSync(recursive: true).whereType<File>().any((file) {
      final bytes = latin1.decode(file.readAsBytesSync());
      return bytes.contains('%PDF') ||
          bytes.contains('"title"') ||
          bytes.contains('"points"') ||
          bytes.contains('/Type');
    });

    // A test that was stopped may have left them outside.
    final ensemble = _Ensemble(server, settings);
    await ensemble.putBack();

    final wire = await Wire.to(server);
    // Sends the app's connections through the wire; the address stays the server's own.
    HttpOverrides.global = _ThroughWire(wire, server);
    try {
      var model = AppModel(root);
      unawaited(model.start());
      await tester.pumpWidget(NotenwartApp(model: model));
      await until(tester, () => shows(key('sign-in')), 'the page to sign in');
      await picture(tester, '01-sign-in');

      // A wrong password is said, and plain HTTP to elsewhere is not even tried.
      await tester.enterText(key('server'), 'http://noten.example.org');
      await tester.enterText(key('address'), settings['address']! as String);
      await tester.enterText(key('password'), 'not the password');
      await tap(tester, key('sign-in'));
      await settle(tester);
      await picture(tester, '02-address-refused');
      expect(model.login, isNull);
      await tester.enterText(key('server'), '$server');
      await tap(tester, key('sign-in'));
      await until(tester, () => shows(key('sign-in-error')), 'that the password is wrong');
      await picture(tester, '03-wrong-password');

      await tester.enterText(key('password'), settings['password']! as String);
      await tap(tester, key('sign-in'));
      await until(tester, () => shows(keyed('part-')), 'the parts');
      await picture(tester, '04-music');
      expect(parts(), isEmpty, reason: 'nothing is kept unasked');

      await tap(tester, keyed('programme-').first);
      await until(tester, () => shows(keyed('item-')), 'the programme');
      await picture(tester, '05-programme');

      await tap(tester, keyed('item-').first);
      await until(tester, () => shows(key('page-0')), 'the first page');
      await picture(tester, '06-player');
      expect(readable(), isFalse, reason: 'what is being looked at is sealed');
      await press(tester, LogicalKeyboardKey.pageDown);
      await until(tester, () => shows(keyed('page-')), 'a page after turning');
      await picture(tester, '07-turned');
      await press(tester, LogicalKeyboardKey.equal);
      await press(tester, LogicalKeyboardKey.equal);
      await tester.pump(const Duration(seconds: 1));
      await picture(tester, '08-zoomed');
      await tester.pump(const Duration(seconds: 5));
      await picture(tester, '09-only-music');
      await press(tester, LogicalKeyboardKey.escape);
      await settle(tester);
      await tap(tester, key('back').last);
      await settle(tester);
      await until(tester, () => parts().isEmpty, 'that nothing stays of what was only looked at');

      // Kept on the device, and there without a connection, also after a new start.
      await tap(tester, keyed('keep-').first);
      await until(tester, () => model.fetching == null && parts().isNotEmpty, 'the parts on the device');
      final own = {
        for (final one in model.music!)
          for (final work in one.works)
            for (final part in work.parts) part.id,
      };
      await until(tester, () => parts().length == own.length, 'every part on the device');
      final marked = {
        for (final one in model.music!)
          for (final work in one.works)
            for (final part in work.parts)
              if (part.markedAt != null) part.id,
      };
      expect(marked, isNotEmpty, reason: 'the rehearsal writes on a part');
      await until(tester, () => markings().length == marked.length, 'what is written on them on the device');
      expect(readable(), isFalse, reason: 'what is kept is sealed');
      await picture(tester, '10-kept');
      // The rest in the other look and in another language, for the pictures.
      Appearance.mode.value = KThemeMode.light;
      tester.platformDispatcher.localesTestValue = const [Locale('pl')];
      addTearDown(tester.platformDispatcher.clearLocalesTestValue);
      wire.cut();
      model.dispose();
      model = AppModel(root);
      unawaited(model.start());
      await tester.pumpWidget(NotenwartApp(key: UniqueKey(), model: model));
      await until(tester, () => shows(key('offline')), 'that there is no connection');
      await picture(tester, '11-offline');
      await tap(tester, keyed('part-').first);
      await until(tester, () => shows(key('page-0')), 'a page without a connection');
      await picture(tester, '12-player-offline');
      await press(tester, LogicalKeyboardKey.escape);
      await settle(tester);

      // What is written on a part, without a connection, too, and without what the leaders wrote.
      await tap(tester, key('part-${marked.first}').first);
      await until(tester, () => strokes().isNotEmpty, 'what is written on the part');
      await picture(tester, '12a-markings');
      final all = strokes().length;
      await tap(tester, key('leaders'));
      await settle(tester);
      expect(strokes().length, inExclusiveRange(0, all), reason: 'one\'s own stay');
      await picture(tester, '12b-own-markings');
      await press(tester, LogicalKeyboardKey.escape);
      await settle(tester);

      // Taken out of the ensemble: the parts go with the next look at the server.
      wire.down = false;
      await ensemble.takeOut();
      try {
        await model.refresh();
        await until(tester, () => parts().isEmpty && markings().isEmpty, 'that parts go with the access');
        await picture(tester, '13-taken-out');
      } finally {
        await ensemble.putBack();
      }
      await model.refresh();
      await until(tester, () => parts().length == own.length, 'the parts again');

      // The server ends every session of the account: everything goes, and signing in needs less typing.
      await _endSessions(server, settings);
      await model.refresh();
      await until(tester, () => shows(key('sign-in')), 'the page to sign in, after the end of the session');
      await until(tester, () => parts().isEmpty && markings().isEmpty, 'that parts go with the session');
      await picture(tester, '14-session-ended');
      await tester.enterText(key('password'), settings['password']! as String);
      await tap(tester, key('sign-in'));
      await until(tester, () => parts().length == own.length, 'the parts of what had been chosen');

      await tap(tester, key('account'));
      await settle(tester);
      await picture(tester, '15-account');
      await tap(tester, key('sign-out'));
      await settle(tester);
      await picture(tester, '16-sure');
      await tap(tester, find.byType(KButton).last);
      await until(tester, () => shows(key('sign-in')), 'the page to sign in, after signing out');
      await tester.pump(const Duration(seconds: 1));
      expect([...parts(), ...markings()], isEmpty);
      expect(await Login.read(), isNull);
      expect(Directory('${root.path}/accounts').listSync(), isEmpty);
      model.dispose();
    } finally {
      HttpOverrides.global = null;
      await Login.forget();
      root.deleteSync(recursive: true);
    }
  });
}

class _ThroughWire extends HttpOverrides {
  _ThroughWire(this.wire, this.server);

  final Wire wire;
  final Uri server;

  @override
  HttpClient createHttpClient(SecurityContext? context) =>
      super.createHttpClient(context)
        ..connectionFactory = (url, _, _) =>
            Socket.startConnect(InternetAddress.loopbackIPv4, url.host == server.host ? wire.port : url.port);
}

/// Whoever looks after the ensemble takes the member out of it and puts them back.
class _Ensemble {
  const _Ensemble(this._server, this._settings);

  final Uri _server;
  final Map<String, Object?> _settings;

  Future<void> takeOut() => _change('DELETE');
  Future<void> putBack() => _change('PUT', _settings['membership']);

  Future<void> _change(String method, [Object? body]) =>
      _as(_server, _settings['manager']! as Map<String, Object?>, (token) async {
        final (status, answer) = await _ask(_server, method, _settings['member']! as String, token: token, body: body);
        expect(status, inInclusiveRange(200, 299), reason: '$answer');
      });
}

/// Ends every session of the member, as they would in the browser after losing the device.
Future<void> _endSessions(Uri server, Map<String, Object?> settings) => _as(server, settings, (token) async {
  final (_, sessions) = await _ask(server, 'GET', '/v1/sessions', token: token);
  // The newest is the one that asks: `_as` ends it.
  final ids = [for (final one in sessions! as List<Object?>) (one! as Map<String, Object?>)['id']! as String]..sort();
  for (final id in ids.take(ids.length - 1)) {
    await _ask(server, 'DELETE', '/v1/sessions/$id', token: token);
  }
});

Future<void> _as(Uri server, Map<String, Object?> who, Future<void> Function(String token) work) async {
  final (status, session) = await _ask(
    server,
    'POST',
    '/v1/sessions',
    body: {'address': who['address'], 'password': who['password']},
  );
  expect(status, 201);
  final token = (session! as Map<String, Object?>)['token']! as String;
  await work(token);
  await _ask(server, 'DELETE', '/v1/sessions/current', token: token);
}

/// A client beside the app, straight to the server.
Future<(int, Object?)> _ask(Uri server, String method, String path, {String? token, Object? body}) async {
  final client = HttpClient()
    ..connectionFactory = (url, _, _) => Socket.startConnect(InternetAddress.loopbackIPv4, url.port);
  try {
    final request = await client.openUrl(method, server.resolve(path));
    if (token != null) request.headers.set('authorization', 'Bearer $token');
    if (body != null) {
      request.headers.contentType = ContentType.json;
      request.write(jsonEncode(body));
    }
    final response = await request.close();
    final text = await utf8.decodeStream(response);
    return (response.statusCode, text.isEmpty ? null : jsonDecode(text));
  } finally {
    client.close(force: true);
  }
}
