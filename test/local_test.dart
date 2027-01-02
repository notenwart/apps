// SPDX-License-Identifier: MIT
// notenwart on this computer: starting it, and everything that can go wrong, against a stand-in that is a real
// program (fake_notenwart.dart).
import 'dart:convert';
import 'dart:io';
import 'dart:ui' show Locale;

import 'package:flutter_test/flutter_test.dart';
import 'package:kernoid_shell/kernoid_shell.dart' show KeyStore;
import 'package:notenwart/app/check.dart';
import 'package:notenwart/app/local.dart';
import 'package:notenwart/app/login.dart';
import 'package:notenwart/app/model.dart';
import 'package:notenwart/app/sealed.dart';
import 'package:notenwart/local/beside.dart';
import 'package:notenwart/local/program.dart';

import 'support.dart';

/// Waits until something is so, or fails.
Future<void> until(bool Function() so, [String? what]) async {
  final waited = Stopwatch()..start();
  while (!so()) {
    if (waited.elapsed > const Duration(seconds: 20)) fail('never: ${what ?? so}');
    await Future<void>.delayed(const Duration(milliseconds: 20));
  }
}

/// Whether somebody takes a connection there. Nobody does if it is refused, or reset: then the program went at the very moment of
/// connecting, which Dart says with a bare [OSError]. Anything else is not known to mean that, and fails the test.
Future<bool> answers(int port) async {
  try {
    (await Socket.connect(InternetAddress.loopbackIPv4, port)).destroy();
    return true;
  } on SocketException catch (error) {
    if (_nobody.contains(error.osError?.errorCode)) return false;
    rethrow;
  } on OSError catch (error) {
    if (_nobody.contains(error.errorCode)) return false;
    rethrow;
  }
}

/// Refused and reset, as the system counts them.
final _nobody = Platform.isMacOS
    ? const {61, 54}
    : Platform.isWindows
    ? const {10061, 1225, 10054, 64}
    : const {111, 104};

class _Locked implements KeyStore {
  @override
  Future<String?> read({required String key}) => throw StateError('locked');
  @override
  Future<void> write({required String key, required String value}) => throw StateError('locked');
  @override
  Future<void> delete({required String key}) => throw StateError('locked');
}

void main() {
  late Directory root;
  late String fake;
  late int port;

  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    // The binding answers every request itself otherwise.
    HttpOverrides.global = null;
    final folder = Directory.systemTemp.createTempSync('notenwart-fake-');
    addTearDown(() => folder.deleteSync(recursive: true));
    fake = '${folder.path}/notenwart${Platform.isWindows ? '.exe' : ''}';
    final flutter = Platform.environment['FLUTTER_ROOT']!;
    final dart = '$flutter/bin/cache/dart-sdk/bin/dart${Platform.isWindows ? '.exe' : ''}';
    final made = await Process.run(dart, ['compile', 'exe', 'test/fake_notenwart.dart', '-o', fake]);
    if (made.exitCode != 0) fail('${made.stdout}${made.stderr}');
  });

  setUp(() async {
    Sealing.instance = FakeSealing();
    KeyStore.instance = KeyStore.memory();
    root = Directory.systemTemp.createTempSync('notenwart-test-');
    final free = await ServerSocket.bind(InternetAddress.loopbackIPv4, 0);
    port = free.port;
    await free.close();
  });
  tearDown(() {
    if (root.existsSync()) root.deleteSync(recursive: true);
  });

  void wish(String what) => File('${root.path}/local/wish')
    ..createSync(recursive: true)
    ..writeAsStringSync(what);
  List<String> starts() => File('${root.path}/local/starts').readAsLinesSync();

  test('the program is the one in the package, and there is none without', () async {
    final app = '${root.path}/${Platform.isMacOS ? 'notenwart.app/Contents/MacOS' : 'notenwart'}/notenwart';
    expect(ProgramBeside.find('notenwart', app: app), isNull);
    final base = Platform.isMacOS ? File(app).parent.parent.path : File(app).parent.path;
    final program = Platform.isMacOS ? 'Helpers/notenwart' : 'program/notenwart${Platform.isWindows ? '.exe' : ''}';
    File('$base/$program').createSync(recursive: true);
    final texts = Platform.isMacOS ? 'Resources/notenwart' : 'program';
    for (final name in ['SOURCE.txt', 'LICENSE', 'licenses.txt']) {
      File('$base/$texts/$name')
        ..createSync(recursive: true)
        ..writeAsStringSync('the text of $name');
    }
    final found = ProgramBeside.find('notenwart', app: app)!;
    expect(found.program.existsSync(), isTrue);
    final said = [
      await for (final entry in LocalMusic.licences(found.texts)) entry.paragraphs.map((one) => one.text).join('|'),
    ];
    expect(said, ['the text of SOURCE.txt|the text of LICENSE', 'the text of licenses.txt']);
  });

  test('a package is refused if its program is missing, another one, or does not run', () async {
    final app = '${root.path}/${Platform.isMacOS ? 'notenwart.app/Contents/MacOS' : 'notenwart'}/notenwart';
    expect(await checkProgram('0.3.0', app: app), 1);
    final base = Platform.isMacOS ? File(app).parent.parent.path : File(app).parent.path;
    final program = File(
      '$base/${Platform.isMacOS ? 'Helpers/notenwart' : 'program/notenwart${Platform.isWindows ? '.exe' : ''}'}',
    )..createSync(recursive: true);
    expect(await checkProgram('0.3.0', app: app), 1);
    program.deleteSync();
    File(fake).copySync(program.path);
    expect(await checkProgram('0.3.0', app: app), 0);
    expect(await checkProgram('0.3.1', app: app), 1);
  });

  group('on this computer', () {
    late AppModel model;
    AppModel make({Duration slowAfter = const Duration(seconds: 10)}) => AppModel(
      root,
      local: LocalMusic(root, program: [fake], port: port, slowAfter: slowAfter),
    );
    setUp(() => model = make());
    tearDown(() async {
      await model.local!.close();
      model.dispose();
    });

    test('there is music after one name, and after the next start without asking', () async {
      await model.start();
      expect(model.login, isNull);
      expect(model.local!.hasLibrary, isFalse);
      await model.useThisComputer(name: 'Tim', library: 'Notes');
      expect(model.local!.step, isNull);
      expect(model.login!.local, isTrue);
      expect(model.login!.name, 'Tim');
      await until(() => model.music != null && model.offline == null);
      expect(model.music!.single.works.single.title, 'March');
      final open = await model.open(model.music!.single.works.single.parts.single);
      await open.close();
      await model.local!.close();
      expect(await answers(port), isFalse);
      model.dispose();

      model = make();
      await model.start();
      expect(model.isLocal, isTrue);
      await until(() => model.login != null && model.local!.step == null);
      expect(model.login!.name, 'Tim');
      // Another secret each time, and the name only once.
      expect(starts(), hasLength(2));
      expect(starts()[0], isNot(starts()[1]));
      expect(starts()[1], isNot(contains('Tim')));
      expect(starts()[0], contains('"library":"Notes"'));
    });

    test('a session that is over is no reason to sign in', () async {
      await model.start();
      await model.useThisComputer(name: 'Tim');
      await until(() => model.music != null);
      final before = model.login!.token;
      await (await (await HttpClient().getUrl(Uri.parse('http://127.0.0.1:$port/forget'))).close()).drain<void>();
      await model.refresh();
      await until(() => model.login?.token != before);
      await model.refresh();
      expect(model.offline, isNull);
      expect(model.farewell, isNull);
    });

    test('leaving it keeps the library', () async {
      await model.start();
      await model.useThisComputer(name: 'Tim');
      await model.leaveThisComputer();
      expect(model.login, isNull);
      expect(model.local!.step, isNull);
      expect(await Login.read(), isNull);
      expect(await answers(port), isFalse);
      expect(model.local!.hasLibrary, isTrue);
      await model.useThisComputer();
      expect(model.login!.name, 'Tim');
    });

    test('the browser opens it at its own address only', () async {
      await model.start();
      await model.useThisComputer(name: 'Tim');
      expect('${await model.browser()}', 'http://127.0.0.1:$port/web#enter=1');
    });

    for (final (what, code) in [
      ('failed:key_store', 'key_store'),
      ('failed:newer_data', 'newer_data'),
      ('crash', 'ended'),
    ]) {
      test('$what is said, and trying again works', () async {
        wish(what);
        await model.start();
        await model.useThisComputer(name: 'Tim');
        expect(model.local!.step, LocalStep.failed);
        expect(model.local!.trouble, isA<ProgramEnded>().having((e) => e.code, 'code', code));
        if (what == 'crash') expect('${model.local!.trouble}', contains('something broke'));
        wish('');
        await model.useThisComputer();
        expect(model.login!.name, 'Tim');
      });
    }

    test('a library whose key is gone stays as it is, and gets no other key', () async {
      await model.start();
      await model.useThisComputer(name: 'Tim');
      await model.leaveThisComputer();
      final kept = KeyStore.instance;
      KeyStore.instance = KeyStore.memory();
      await model.useThisComputer();
      expect(model.local!.trouble, isA<ProgramEnded>().having((e) => e.code, 'code', 'key'));
      expect(starts(), hasLength(1));
      KeyStore.instance = kept;
      await model.useThisComputer();
      expect(model.login!.name, 'Tim');
    });

    test('a library whose key is gone can be put beside for a new one', () async {
      Directory('${root.path}/local/data').createSync(recursive: true);
      File('${root.path}/local/data/notenwart.db').writeAsStringSync('sealed');
      await model.start();
      await model.useThisComputer();
      expect(model.local!.keyGone, isTrue);
      await model.beginAnew();
      expect(model.local!.step, isNull);
      expect(model.local!.hasLibrary, isFalse);
      final beside = Directory('${root.path}/local')
          .listSync()
          .whereType<Directory>()
          .where((d) => d.path.contains('data-'));
      expect(File('${beside.single.path}/notenwart.db').readAsStringSync(), 'sealed');
      await model.useThisComputer(name: 'Tim', library: 'Notes');
      expect(model.login!.local, isTrue);
    });

    test('a key store that does not open is said, and nothing is made', () async {
      KeyStore.instance = _Locked();
      await model.local!.open(name: 'Tim', language: 'en');
      expect(model.local!.trouble, isA<ProgramEnded>().having((e) => e.code, 'code', 'key_store'));
      expect(model.local!.hasLibrary, isFalse);
    });

    test('a system in another language gets English', () async {
      final dispatcher = TestWidgetsFlutterBinding.instance.platformDispatcher;
      addTearDown(dispatcher.clearLocalesTestValue);
      dispatcher.localesTestValue = const [Locale('fr'), Locale('cs')];
      await model.start();
      await model.useThisComputer(name: 'Tim');
      expect(model.login, isNotNull);
      expect(starts().single, contains('"language":"en"'));
    });

    test('a port that is only just being given back is waited for', () async {
      final other = await ServerSocket.bind(InternetAddress.loopbackIPv4, port);
      await model.start();
      final opening = model.useThisComputer(name: 'Tim');
      await until(() => File('${root.path}/local/starts').existsSync());
      await other.close();
      await opening;
      expect(model.login, isNotNull);
    });

    test('a port that is taken is said', () async {
      final other = await ServerSocket.bind(InternetAddress.loopbackIPv4, port);
      await model.start();
      await model.useThisComputer(name: 'Tim');
      expect(model.local!.trouble, isA<ProgramEnded>().having((e) => e.code, 'code', 'port'));
      await other.close();
    });

    test('a program that is not there is said', () async {
      final local = LocalMusic(root, program: ['${root.path}/nothing'], port: port);
      expect(await local.open(language: 'en'), isNull);
      expect(local.trouble, isA<ProgramEnded>().having((e) => e.code, 'code', 'start'));
    });

    test('waiting is shown, and can be left', () async {
      model.dispose();
      model = make(slowAfter: const Duration(milliseconds: 300));
      await model.start();
      for (final (what, step) in [
        ('key_store', LocalStep.keyStore),
        ('migrating', LocalStep.migrating),
        ('silent', LocalStep.starting),
      ]) {
        wish(what);
        final opening = model.useThisComputer(name: 'Tim');
        await until(() => model.local!.step == step && model.local!.slow, what);
        await model.leaveThisComputer();
        await opening;
        expect(model.local!.step, isNull);
        expect(model.login, isNull);
      }
    });

    test('that it ended by itself is said', () async {
      await model.start();
      await model.useThisComputer(name: 'Tim');
      await until(() => model.music != null);
      try {
        await (await HttpClient().getUrl(Uri.parse('http://127.0.0.1:$port/crash'))).close();
      } on HttpException {
        // It went while answering.
      }
      await until(() => model.local!.step == LocalStep.failed);
      await model.useThisComputer();
      expect(model.local!.step, isNull);
      expect(model.login, isNotNull);
    });

    test('it ends with the app, also when that is killed', () async {
      final data = Directory('${root.path}/local/data')..createSync(recursive: true);
      final app = await Process.start(fake, ['parent', fake, 'local', '--app', '--dir', data.path, '--port', '$port']);
      await app.stdout
          .transform(utf8.decoder)
          .transform(const LineSplitter())
          .firstWhere((said) => said.contains('ready'));
      expect(await answers(port), isTrue);
      app.kill(ProcessSignal.sigkill);
      await app.exitCode;
      final waited = Stopwatch()..start();
      while (await answers(port)) {
        if (waited.elapsed > const Duration(seconds: 10)) fail('it still runs');
        await Future<void>.delayed(const Duration(milliseconds: 50));
      }
    });

    test('a program that does not listen is ended', () async {
      wish('deaf');
      final heard = <ProgramState>[];
      Directory('${root.path}/local/data').createSync(recursive: true);
      final program = await LocalProgram.start(
        fake,
        ['local', '--dir', '${root.path}/local/data', '--port', '$port'],
        first: {'secret': 'x', 'key': 'y'},
        heard: heard.add,
      );
      expect(await program.ready, port);
      expect(heard, [ProgramState.starting, ProgramState.ready]);
      await program.stop(patience: const Duration(milliseconds: 300));
      expect(await answers(port), isFalse);
    });
  });
}
