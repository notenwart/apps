// SPDX-License-Identifier: MIT
// notenwart on this computer: fetching it, starting it, and everything that can go wrong, against a stand-in that is a real
// program (fake_notenwart.dart).
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:ui' show Locale;

import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kernoid_shell/kernoid_shell.dart' show KeyStore;
import 'package:notenwart/app/local.dart';
import 'package:notenwart/app/login.dart';
import 'package:notenwart/app/model.dart';
import 'package:notenwart/app/sealed.dart';
import 'package:notenwart/local/install.dart';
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

Future<bool> answers(int port) async {
  try {
    (await Socket.connect(InternetAddress.loopbackIPv4, port)).destroy();
    return true;
  } on SocketException {
    return false;
  }
}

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

  group('the program is fetched', () {
    late HttpServer github;
    late List<int> archive;
    late Future<void> Function(HttpRequest request) give;
    var asked = 0;

    setUp(() async {
      asked = 0;
      final made = Directory('${root.path}/made/notenwart-0.3.1-x')..createSync(recursive: true);
      File(fake).copySync('${made.path}/${fake.split('/').last}');
      await Process.run('tar', ['-czf', '${root.path}/a.tar.gz', '-C', made.parent.path, 'notenwart-0.3.1-x']);
      archive = File('${root.path}/a.tar.gz').readAsBytesSync();
      give = (request) async {
        request.response
          ..contentLength = archive.length
          ..add(archive);
        await request.response.close();
      };
      github = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      github.listen((request) {
        asked++;
        unawaited(give(request).catchError((_) {}));
      });
    });
    tearDown(() => github.close(force: true));

    Release release({String? sum, String version = '0.3.1'}) {
      final one = (file: 'notenwart-0.3.1-x.tar.gz', sha256: sum ?? '${sha256.convert(archive)}', size: archive.length);
      return Release(
        program: 'notenwart',
        version: version,
        from: 'http://127.0.0.1:${github.port}/v$version/',
        archives: {'macos-arm64': one, 'linux-x64': one, 'linux-arm64': one, 'windows-x64': one},
      );
    }

    Directory folder() => Directory('${root.path}/programs');
    Installer installer({String? sum, String version = '0.3.1'}) => Installer(
      release(sum: sum, version: version),
      folder(),
      patience: const Duration(seconds: 1),
    );
    Matcher fails(InstallTrouble why) => throwsA(isA<NotInstalled>().having((e) => e.why, 'why', why));
    void nothingLeft() => expect(folder().existsSync() ? folder().listSync() : const <Object>[], isEmpty);

    test('once, and is a program then', () async {
      final shares = <double>[];
      final program = await installer().install(progress: shares.add);
      expect(shares.last, 1);
      expect(program.path, endsWith(['0.3.1', fake.split('/').last].join(Platform.pathSeparator)));
      if (!Platform.isWindows) expect(program.statSync().mode & 0x40, isNot(0));
      expect(folder().listSync(), hasLength(1));
      await installer().install();
      expect(asked, 1);
    });

    test('not if it is another one', () async {
      await expectLater(installer(sum: 'f' * 64).install(), fails(InstallTrouble.wrong));
      nothingLeft();
    });

    test('not if there is more of it than there should be', () async {
      give = (request) async {
        request.response.add([...archive, 1]);
        await request.response.close();
      };
      await expectLater(installer().install(), fails(InstallTrouble.wrong));
      nothingLeft();
    });

    test('anew after it broke off, or nothing more came', () async {
      final whole = give;
      give = (request) async {
        request.response
          ..bufferOutput = false
          ..contentLength = archive.length
          ..add(archive.sublist(0, archive.length ~/ 2));
        // Less than it said: Dart's server then cuts the connection.
        await request.response.close();
      };
      final patient = Installer(release(), folder(), patience: const Duration(minutes: 5));
      await expectLater(patient.install(), fails(InstallTrouble.brokenOff));
      nothingLeft();
      give = (request) async {
        request.response
          ..bufferOutput = false
          ..contentLength = archive.length
          ..add(archive.sublist(0, 1000));
        await request.response.flush();
      };
      await expectLater(installer().install(), fails(InstallTrouble.brokenOff));
      nothingLeft();
      give = whole;
      expect((await installer().install()).existsSync(), isTrue);
    });

    test('not without an answer, or with a no', () async {
      give = (request) async {
        request.response.statusCode = 404;
        await request.response.close();
      };
      await expectLater(installer().install(), fails(InstallTrouble.missing));
      final one = installer();
      await github.close(force: true);
      await expectLater(one.install(), fails(InstallTrouble.unreachable));
      nothingLeft();
    });

    test('until somebody stops it', () async {
      give = (request) async {
        request.response
          ..bufferOutput = false
          ..contentLength = archive.length
          ..add(archive.sublist(0, 1000));
        await request.response.flush();
      };
      final one = installer();
      final going = expectLater(one.install(progress: (_) => one.stop()), fails(InstallTrouble.stopped));
      await going;
      nothingLeft();
    });

    test(
      'and set up; a newer one takes its place once it runs, and without a connection the older one goes on',
      () async {
        LocalMusic local(String version) => LocalMusic(
          root,
          release: release(version: version),
          port: port,
          patience: const Duration(seconds: 1),
        );
        List<String> versions() => [
          for (final entry in Directory('${root.path}/local/program').listSync())
            entry.uri.pathSegments.lastWhere((part) => part.isNotEmpty),
        ];
        var one = local('0.3.1');
        expect(await one.needed(), isTrue);
        expect(await one.open(name: 'Tim', language: 'en'), isNotNull);
        expect(await one.needed(), isFalse);
        await one.close();

        final whole = give;
        give = (request) async {
          request.response.statusCode = 503;
          await request.response.close();
        };
        one = local('0.3.2');
        expect(await one.open(language: 'en'), isNotNull);
        expect(versions(), ['0.3.1']);
        await one.close();
        // Of another line: the app could not talk to it.
        one = local('0.4.0');
        expect(await one.open(language: 'en'), isNull);
        expect(one.trouble, isA<NotInstalled>());

        give = whole;
        one = local('0.3.2');
        expect(await one.open(language: 'en'), isNotNull);
        expect(versions(), ['0.3.2']);
        await one.close();
      },
      skip: Platform.isWindows ? 'the archive is made with another tar' : false,
    );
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
