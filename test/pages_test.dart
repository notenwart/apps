// SPDX-License-Identifier: MIT
// The pages without a server and without the Rust side: what is on them in every language, and playing from them.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kernoid_bridge/kernoid_bridge.dart' show PdfError;
import 'package:kernoid_shell/app/appearance.dart';
import 'package:kernoid_shell/kernoid_shell.dart' show KeyStore;
import 'package:kernoid_ui/ui.dart' show KThemeMode;
import 'package:notenwart/api/api.g.dart';
import 'package:notenwart/api/transport.dart';
import 'package:notenwart/app/app.dart';
import 'package:notenwart/app/local.dart';
import 'package:notenwart/app/login.dart';
import 'package:notenwart/app/markings.dart';
import 'package:notenwart/app/model.dart';
import 'package:notenwart/app/score.dart';
import 'package:notenwart/app/sealed.dart';
import 'package:notenwart/local/install.dart';
import 'package:notenwart/local/program.dart';
import 'package:notenwart/pages/manage.dart' show openInBrowser;

import 'support.dart';

/// Somebody signed in, without a server behind it.
class _Model extends AppModel {
  _Model(Directory root, {bool signedIn = true}) : this.at(root, signedIn: signedIn);

  _Model.at(super.root, {this.signedIn = true, super.local}) {
    starting = false;
    library = 'Notenschrank';
    music = read(someMusic());
  }

  final bool signedIn;
  final opened = <String>[];

  @override
  Login? get login => signedIn
      ? Login(
          server: Uri.parse('https://noten.example.org'),
          account: tim,
          address: 'tim@band.example',
          name: 'Tim',
          expiresAt: DateTime.now().add(const Duration(days: 20)),
          token: 'ks1.x',
        )
      : null;

  @override
  Future<OpenPart> open(MyPart part) async {
    opened.add(part.id);
    return OpenPart(SealedFile(File(part.id), about: '', key: ''));
  }

  final damagedParts = <String>[];
  Future<Markings?> Function() written = () async => null;

  @override
  Future<Markings?> markings(MyPart part) => written();

  @override
  Future<void> damaged(MyPart part) async => damagedParts.add(part.id);

  @override
  Future<void> refresh() async {}
}

/// notenwart on this computer without a program: the tests say how far it is.
class _Local extends LocalMusic {
  _Local(super.root)
    : super(
        release: const Release(program: 'notenwart', version: '0.3.0', from: '', archives: {}),
        slowAfter: const Duration(seconds: 1),
      );

  bool there = false;

  @override
  bool get hasLibrary => there;

  @override
  int? get size => 34567890;

  @override
  Future<bool> needed() async => !there;

  void at(LocalStep? now, {double share = 0, bool slow = false, Object? trouble}) {
    step = now;
    this.share = share;
    this.slow = slow;
    this.trouble = trouble;
    notifyListeners();
  }
}

/// Nobody, or somebody, who plays from this computer.
class _LocalModel extends _Model {
  _LocalModel(super.root, _Local local, {super.signedIn}) : super.at(local: local);

  final asked = <String?>[];
  int left = 0;

  @override
  Login? get login => signedIn
      ? Login(
          server: Uri.parse('http://127.0.0.1:8049'),
          account: tim,
          address: 'me@localhost',
          name: 'Tim',
          expiresAt: DateTime.now().add(const Duration(days: 2)),
          token: 'ks1.x',
          local: true,
        )
      : null;

  @override
  Future<void> useThisComputer({String? name, String? library}) async {
    asked.add(name);
    expect(library, name == null ? isNull : 'My music');
  }

  @override
  Future<void> leaveThisComputer() async => left++;

  @override
  Future<Uri> browser() async => Uri.parse('http://127.0.0.1:8049/web#enter=1');
}

/// Three pages of paper.
class _Paper implements Score {
  @override
  final List<ui.Size> pages = List.filled(3, const ui.Size(595, 842));
  bool closed = false;

  @override
  Future<DrawnPage> draw(int page, int width) async {
    final recorder = ui.PictureRecorder();
    ui.Canvas(recorder).drawColor(const ui.Color(0xFFFFFFFF), ui.BlendMode.src);
    return DrawnPage(recorder.endRecording().toImageSync(8, 8), incomplete: page == 2);
  }

  @override
  void close() => closed = true;
}

void main() {
  late Directory root;
  final papers = <_Paper>[];
  final reallyOpen = Score.open;
  setUp(() {
    KeyStore.instance = KeyStore.memory();
    root = Directory.systemTemp.createTempSync('notenwart-test-');
    papers.clear();
    Score.open = (_) async {
      papers.add(_Paper());
      return papers.last;
    };
  });
  tearDown(() {
    Score.open = reallyOpen;
    root.deleteSync(recursive: true);
  });

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
  }

  Future<_Model> show(WidgetTester tester, {Size size = const Size(500, 900), bool signedIn = true}) async {
    tester.view
      ..physicalSize = size
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final model = _Model(root, signedIn: signedIn);
    addTearDown(model.dispose);
    await tester.pumpWidget(NotenwartApp(model: model));
    await settle(tester);
    return model;
  }

  Future<void> openFirst(WidgetTester tester) async {
    await tester.tap(find.byKey(const ValueKey('part-$march')));
    await settle(tester);
  }

  Future<void> press(WidgetTester tester, LogicalKeyboardKey key) async {
    await tester.sendKeyEvent(key);
    await settle(tester);
  }

  bool page(int number) => find.byKey(ValueKey('page-$number')).evaluate().isNotEmpty;

  /// Takes the pages off the screen, so that their timers end.
  Future<void> leave(WidgetTester tester) => tester.pumpWidget(const SizedBox());

  testWidgets('every language fits on a small phone', (tester) async {
    for (final language in ['en', 'de', 'pl', 'fr']) {
      tester.platformDispatcher.localesTestValue = [Locale(language)];
      addTearDown(tester.platformDispatcher.clearLocalesTestValue);
      for (final signedIn in [false, true]) {
        await show(tester, size: const Size(360, 640), signedIn: signedIn);
        expect(tester.takeException(), isNull, reason: language);
        if (!signedIn) {
          final words = {'de': 'Anmelden', 'pl': 'Zaloguj się'}[language] ?? 'Sign in';
          expect(find.text(words), findsOneWidget);
        } else {
          await tester.tap(find.byKey(const ValueKey('account')));
          await settle(tester);
          expect(tester.takeException(), isNull, reason: language);
        }
        await leave(tester);
      }
    }
  });

  group('this computer or a server:', () {
    Future<(_LocalModel, _Local)> showLocal(
      WidgetTester tester, {
      bool signedIn = false,
      bool there = false,
      Size size = const Size(900, 800),
    }) async {
      tester.view
        ..physicalSize = size
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final local = _Local(root)..there = there;
      final model = _LocalModel(root, local, signedIn: signedIn);
      addTearDown(model.dispose);
      await tester.pumpWidget(NotenwartApp(model: model));
      await settle(tester);
      return (model, local);
    }

    testWidgets('the first start asks, and both ways go on', (tester) async {
      final (model, _) = await showLocal(tester);
      expect(find.textContaining('about 35 MB'), findsOneWidget);
      // Not without a name.
      await tester.tap(find.byKey(const ValueKey('this-computer')));
      await settle(tester);
      expect(model.asked, isEmpty);
      await tester.enterText(find.byKey(const ValueKey('name')), ' Tim ');
      await settle(tester);
      await tester.tap(find.byKey(const ValueKey('this-computer')));
      expect(model.asked, ['Tim']);

      await tester.tap(find.byKey(const ValueKey('at-server')));
      await settle(tester);
      expect(find.byKey(const ValueKey('server')), findsOneWidget);
      await tester.ensureVisible(find.byKey(const ValueKey('other-place')));
      await settle(tester);
      await tester.tap(find.byKey(const ValueKey('other-place')));
      await settle(tester);
      expect(find.byKey(const ValueKey('this-computer')), findsOneWidget);
      await leave(tester);
    });

    testWidgets('a library that is there is opened without a question', (tester) async {
      final (model, _) = await showLocal(tester, there: true);
      expect(find.byKey(const ValueKey('name')), findsNothing);
      await tester.tap(find.byKey(const ValueKey('this-computer')));
      expect(model.asked, [null]);
      await leave(tester);
    });

    testWidgets('without notenwart for this device nobody is asked', (tester) async {
      await show(tester, signedIn: false);
      expect(find.byKey(const ValueKey('this-computer')), findsNothing);
      expect(find.byKey(const ValueKey('other-place')), findsNothing);
      await leave(tester);
    });

    testWidgets('waiting always says for what, and can be left', (tester) async {
      final (model, local) = await showLocal(tester);
      for (final (step, words) in [
        (LocalStep.fetching, 'being fetched'),
        (LocalStep.starting, 'is starting'),
        (LocalStep.migrating, 'new version'),
        (LocalStep.keyStore, 'Always Allow'),
      ]) {
        local.at(step, share: 0.5);
        await settle(tester);
        expect(find.textContaining(words), findsOneWidget);
        expect(find.byKey(const ValueKey('local-again')), findsNothing);
      }
      local.at(LocalStep.starting, slow: true);
      await settle(tester);
      await tester.tap(find.byKey(const ValueKey('local-again')));
      expect(model.asked, [null]);
      await tester.tap(find.byKey(const ValueKey('local-leave')));
      expect(model.left, 1);
      await leave(tester);
    });

    testWidgets('every reason has its own words in every language, and they fit', (tester) async {
      addTearDown(tester.platformDispatcher.clearAllTestValues);
      for (final language in ['en', 'de', 'pl']) {
        for (final scale in [1.0, 3.12]) {
          tester.platformDispatcher
            ..localesTestValue = [Locale(language)]
            ..textScaleFactorTestValue = scale;
          final (_, local) = await showLocal(tester, size: const Size(500, 600));
          expect(tester.takeException(), isNull, reason: '$language, $scale');
          final said = <String>{};
          final reasons = [
            for (final why in InstallTrouble.values)
              if (why != InstallTrouble.stopped) NotInstalled(why, 'detail'),
            for (final code in ['key_store', 'key', 'port', 'in_use', 'newer_data', 'folder', 'other'])
              ProgramEnded(code),
            const SignInStopped(Unfit.keyStore),
          ];
          for (final reason in reasons) {
            local.at(LocalStep.failed, trouble: reason);
            await settle(tester);
            expect(tester.takeException(), isNull, reason: '$language, $scale, $reason');
            final notice = find.byKey(const ValueKey('local-failed'));
            said.add(tester.widget<Text>(find.descendant(of: notice, matching: find.byType(Text)).first).data!);
            expect(find.byKey(const ValueKey('local-again')), findsOneWidget);
          }
          expect(said, hasLength(reasons.length));
          await leave(tester);
        }
      }
    });

    testWidgets('music of this computer is managed in the browser, and nothing is kept twice', (tester) async {
      final opened = <Uri>[];
      final really = openInBrowser;
      addTearDown(() => openInBrowser = really);
      var works = true;
      openInBrowser = (address) async {
        opened.add(address);
        return works;
      };
      final (model, _) = await showLocal(tester, signedIn: true);
      expect(find.byKey(const ValueKey('keep-$band')), findsNothing);
      expect(find.textContaining('Without signing in again'), findsNothing);
      await tester.tap(find.byKey(const ValueKey('manage')));
      await settle(tester);
      expect('${opened.single}', 'http://127.0.0.1:8049/web#enter=1');
      works = false;
      await tester.tap(find.byKey(const ValueKey('manage')));
      await settle(tester);
      expect(find.text('The browser could not be opened.'), findsOneWidget);
      await tester.tap(find.text('Back'));
      await settle(tester);

      await tester.tap(find.byKey(const ValueKey('account')));
      await settle(tester);
      expect(find.byKey(const ValueKey('sign-out')), findsNothing);
      expect(find.textContaining(model.local!.data.path), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('leave-computer')));
      await settle(tester);
      await tester.tap(find.text('Use a server instead').last);
      await settle(tester);
      expect(model.left, 1);
      await leave(tester);
    });

    testWidgets('what can be tapped has a name and room, and text stands out from its ground', (tester) async {
      final semantics = tester.ensureSemantics();
      addTearDown(tester.platformDispatcher.clearAllTestValues);
      for (final brightness in Brightness.values) {
        tester.platformDispatcher.platformBrightnessTestValue = brightness;
        final (_, local) = await showLocal(tester);
        for (final step in [null, LocalStep.failed]) {
          local.at(step, trouble: const ProgramEnded('other', 'detail'));
          await settle(tester);
          await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
          await expectLater(tester, meetsGuideline(textContrastGuideline));
        }
        await leave(tester);
      }
      semantics.dispose();
    });
  });

  testWidgets('turns pages with keys and goes on to the next piece', (tester) async {
    final model = await show(tester);
    await openFirst(tester);
    expect(page(0), isTrue);
    for (final (key, at) in [
      (LogicalKeyboardKey.pageDown, 1),
      (LogicalKeyboardKey.arrowRight, 2),
      (LogicalKeyboardKey.pageUp, 1),
      (LogicalKeyboardKey.space, 2),
    ]) {
      await press(tester, key);
      expect(page(at), isTrue, reason: '${key.keyLabel} to $at');
    }
    expect(find.byKey(const ValueKey('part-note')), findsOneWidget, reason: 'something is missing on the last page');
    await press(tester, LogicalKeyboardKey.pageDown);
    expect(model.opened, [march, lake]);
    expect(page(0), isTrue);
    expect(papers.first.closed, isTrue);
    // Back again to where one came from: the last page.
    await press(tester, LogicalKeyboardKey.pageUp);
    expect(model.opened, [march, lake, march]);
    expect(page(2), isTrue);
    await press(tester, LogicalKeyboardKey.escape);
    expect(papers.every((one) => one.closed), isTrue);
    expect(find.byKey(const ValueKey('part-$march')), findsOneWidget);
    await leave(tester);
  });

  testWidgets('keys work with the music alone, and again after another window was in front', (tester) async {
    await show(tester);
    await openFirst(tester);
    await tester.pump(const Duration(seconds: 5));
    await tester.pump();
    expect(find.byKey(const ValueKey('back')), findsNothing, reason: 'the bars are away');
    await press(tester, LogicalKeyboardKey.pageDown);
    expect(page(1), isTrue);
    // macOS sends no keys to an app that is not in front; Flutter drops those of a test.
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    await tester.pump();
    await press(tester, LogicalKeyboardKey.pageDown);
    expect(page(1), isTrue, reason: 'not in front');
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();
    await press(tester, LogicalKeyboardKey.pageDown);
    expect(page(2), isTrue);
    await press(tester, LogicalKeyboardKey.escape);
    expect(find.byKey(const ValueKey('part-$march')), findsOneWidget);
    await leave(tester);
  }, variant: TargetPlatformVariant.desktop());

  testWidgets('a pedal held down turns one page', (tester) async {
    await show(tester);
    await openFirst(tester);
    await tester.sendKeyDownEvent(LogicalKeyboardKey.pageDown);
    await tester.sendKeyRepeatEvent(LogicalKeyboardKey.pageDown);
    await tester.sendKeyRepeatEvent(LogicalKeyboardKey.pageDown);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.pageDown);
    await settle(tester);
    expect(page(1), isTrue);
    await leave(tester);
  });

  testWidgets('tapping at the side and swiping turn, tapping in the middle leaves only the music', (tester) async {
    await show(tester);
    await openFirst(tester);
    await tester.tapAt(const Offset(480, 450));
    await settle(tester);
    expect(page(1), isTrue);
    await tester.tapAt(const Offset(20, 450));
    await settle(tester);
    expect(page(0), isTrue);
    await tester.dragFrom(const Offset(400, 450), const Offset(-250, 0));
    await settle(tester);
    expect(page(1), isTrue);
    await tester.dragFrom(const Offset(250, 300), const Offset(0, 250));
    await settle(tester);
    expect(page(1), isTrue, reason: 'up and down turns nothing');

    final number = find.byKey(const ValueKey('page-number'));
    expect(number, findsOneWidget);
    await tester.tapAt(const Offset(250, 450));
    await settle(tester);
    expect(number, findsNothing);
    await tester.tapAt(const Offset(250, 450));
    await settle(tester);
    expect(number, findsOneWidget);
    await tester.pump(const Duration(seconds: 5));
    expect(number, findsNothing, reason: 'it goes by itself');
    await leave(tester);
  });

  testWidgets('zoomed in, dragging moves the page instead of turning it', (tester) async {
    await show(tester);
    await openFirst(tester);
    await press(tester, LogicalKeyboardKey.equal);
    await press(tester, LogicalKeyboardKey.equal);
    await tester.dragFrom(const Offset(400, 450), const Offset(-250, 0));
    await settle(tester);
    expect(page(0), isTrue);
    await press(tester, LogicalKeyboardKey.digit0);
    await tester.dragFrom(const Offset(400, 450), const Offset(-250, 0));
    await settle(tester);
    expect(page(1), isTrue);
    await leave(tester);
  });

  testWidgets('two pages side by side where there is room, or one if somebody wants it so', (tester) async {
    await show(tester, size: const Size(1200, 850));
    await openFirst(tester);
    expect(page(0) && page(1), isTrue);
    await press(tester, LogicalKeyboardKey.pageDown);
    expect(page(2), isTrue);
    await press(tester, LogicalKeyboardKey.home);
    await tester.tap(find.byKey(const ValueKey('two-pages')));
    await settle(tester);
    expect(page(0), isTrue);
    expect(page(1), isFalse);
    await leave(tester);
  });

  testWidgets('says why a part does not open', (tester) async {
    Score.open = (_) => throw PdfError.unreadable;
    await show(tester);
    await openFirst(tester);
    expect(find.byKey(const ValueKey('part-error')), findsOneWidget);
    await leave(tester);
  });

  testWidgets('shows what is written on a part, and hides what the leaders wrote', (tester) async {
    final model = await show(tester);
    final markings = Markings([for (final layer in someMarkings()) LayerView.fromJson(layer)]);
    model.written = () async => markings;
    List<String> colours(int page) {
      final paint = tester.widget<CustomPaint>(find.byKey(ValueKey('markings-$page')));
      return [for (final stroke in (paint.foregroundPainter! as MarkingsPainter).strokes) stroke.colour];
    }

    await openFirst(tester);
    expect(colours(0), ['#ff0000', '#0000ff']);
    await tester.tap(find.byKey(const ValueKey('leaders')));
    await settle(tester);
    expect(colours(0), ['#0000ff']);
    await press(tester, LogicalKeyboardKey.pageDown);
    expect(colours(1), isEmpty);
    await leave(tester);
  });

  testWidgets('says if what is written on a part is missing, and shows the music', (tester) async {
    final model = await show(tester);
    model.written = () => throw const NoAnswer(Trouble.unreachable);
    await openFirst(tester);
    expect(page(0), isTrue);
    expect(find.byKey(const ValueKey('part-note')), findsOneWidget);
    expect(find.byKey(const ValueKey('leaders')), findsNothing);
    await leave(tester);
  });

  testWidgets('a damaged part is fetched again, once', (tester) async {
    final paper = Score.open;
    var tries = 0;
    Score.open = (file) => ++tries == 1 ? throw const Unsealable() : paper(file);
    final model = await show(tester);
    await openFirst(tester);
    expect(page(0), isTrue);
    expect(model.opened, [march, march]);
    expect(model.damagedParts, [march]);
    await leave(tester);

    Score.open = (_) => throw const Unsealable();
    final again = await show(tester);
    await openFirst(tester);
    expect(find.byKey(const ValueKey('part-error')), findsOneWidget);
    expect(again.opened, hasLength(2));
    await leave(tester);
  });

  testWidgets("the system's clock stands out from the page, whatever appearance is chosen", (tester) async {
    addTearDown(() => Appearance.mode.value = KThemeMode.system);
    addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
    await show(tester);
    Future<void> expectSigns(KThemeMode mode, Brightness system, Brightness signs) async {
      tester.platformDispatcher.platformBrightnessTestValue = system;
      Appearance.mode.value = mode;
      await settle(tester);
      expect(SystemChrome.latestStyle?.statusBarIconBrightness, signs, reason: '$mode on a $system system');
      expect(SystemChrome.latestStyle?.statusBarBrightness, isNot(signs));
    }

    await expectSigns(KThemeMode.system, Brightness.light, Brightness.dark);
    await expectSigns(KThemeMode.system, Brightness.dark, Brightness.light);
    await expectSigns(KThemeMode.light, Brightness.dark, Brightness.dark);
    await expectSigns(KThemeMode.dark, Brightness.light, Brightness.light);
    await leave(tester);
  });

  testWidgets('searches in titles and parts', (tester) async {
    await show(tester);
    await tester.enterText(find.byKey(const ValueKey('search')), 'tenor');
    await settle(tester);
    expect(find.byKey(const ValueKey('part-$hymn')), findsOneWidget);
    expect(find.byKey(const ValueKey('part-$march')), findsNothing);
    await leave(tester);
  });

  testWidgets('says what the app sends and keeps, also before signing in', (tester) async {
    for (final signedIn in [false, true]) {
      await show(tester, signedIn: signedIn);
      if (signedIn) {
        await tester.tap(find.byKey(const ValueKey('account')));
        await settle(tester);
      }
      await tester.ensureVisible(find.byKey(const ValueKey('privacy')));
      await settle(tester);
      await tester.tap(find.byKey(const ValueKey('privacy')));
      await settle(tester);
      expect(find.textContaining('Nobody else receives anything'), findsOneWidget);
      await leave(tester);
    }
  });

  group('for everybody:', () {
    testWidgets('text three times as large fits on a small phone', (tester) async {
      addTearDown(tester.platformDispatcher.clearAllTestValues);
      for (final language in ['en', 'de', 'pl']) {
        for (final scale in [1.4, 2.0, 3.12]) {
          tester.platformDispatcher
            ..localesTestValue = [Locale(language)]
            ..textScaleFactorTestValue = scale;
          final reason = '$language, $scale';
          await show(tester, size: const Size(375, 667), signedIn: false);
          expect(tester.takeException(), isNull, reason: 'signing in, $reason');
          await leave(tester);
          await show(tester, size: const Size(375, 667));
          expect(tester.takeException(), isNull, reason: 'the music, $reason');
          await tester.tap(find.byKey(const ValueKey('account')));
          await settle(tester);
          expect(tester.takeException(), isNull, reason: 'the account, $reason');
          final list = tester.state<ScrollableState>(find.byType(Scrollable).last).position;
          list.jumpTo(list.maxScrollExtent);
          await settle(tester);
          expect(tester.takeException(), isNull, reason: 'the end of the account, $reason');
          await tester.tap(find.byKey(const ValueKey('back')).last);
          await settle(tester);
          await tester.ensureVisible(find.byKey(const ValueKey('part-$march')));
          await settle(tester);
          await openFirst(tester);
          expect(page(0), isTrue);
          expect(tester.takeException(), isNull, reason: 'playing, $reason');
          expect(find.textContaining('Trompete 1'), findsWidgets, reason: reason);
          await leave(tester);
        }
      }
    });

    testWidgets('what can be tapped has a name and room, and text stands out from its ground', (tester) async {
      final semantics = tester.ensureSemantics();
      addTearDown(tester.platformDispatcher.clearAllTestValues);
      for (final brightness in Brightness.values) {
        tester.platformDispatcher.platformBrightnessTestValue = brightness;
        for (final signedIn in [false, true]) {
          await show(tester, signedIn: signedIn);
          await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
          await expectLater(tester, meetsGuideline(textContrastGuideline));
          if (signedIn) {
            await tester.tap(find.byKey(const ValueKey('account')));
            await settle(tester);
            await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
            await expectLater(tester, meetsGuideline(textContrastGuideline));
            await tester.tap(find.byKey(const ValueKey('back')).last);
            await settle(tester);
            await openFirst(tester);
            await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
          }
          await leave(tester);
        }
      }
      semantics.dispose();
    });

    testWidgets('a screen reader finds headings beside the buttons, not in their names', (tester) async {
      final semantics = tester.ensureSemantics();
      await show(tester);
      final labels = <String>[];
      void walk(SemanticsNode node) {
        if (!node.isMergedIntoParent) labels.add(node.getSemanticsData().label);
        node.visitChildren((child) {
          walk(child);
          return true;
        });
      }

      walk(tester.binding.renderViews.first.owner!.semanticsOwner!.rootSemanticsNode!);
      expect(labels, contains('WORKS'));
      expect(labels.where((label) => label.contains('WORKS') && label != 'WORKS'), isEmpty);
      await leave(tester);
      semantics.dispose();
    });

    testWidgets('a programme is read line by line, and plays from any piece', (tester) async {
      final semantics = tester.ensureSemantics();
      final model = await show(tester);
      final music = someMusic();
      music.first['programmes'] = [
        {
          'id': 'p',
          'ensemble': band,
          'name': 'Spring concert',
          'date': '2999-03-17',
          'start_time': '19:30:00',
          'venue': 'Town hall',
          'notes': null,
          'items': [
            {
              'work': {'id': lake, 'title': 'Abendlied'},
            },
            {'label': 'Interval'},
            {
              'work': {'id': march, 'title': 'Marsch'},
            },
          ],
        },
      ];
      model
        ..music = read(music)
        ..notifyListeners();
      await settle(tester);
      await tester.ensureVisible(find.byKey(const ValueKey('programme-p')));
      await tester.tap(find.byKey(const ValueKey('programme-p')));
      await settle(tester);
      expect(find.bySemanticsLabel('Interval'), findsOne, reason: 'the break is not part of a piece');
      await tester.tap(find.byKey(const ValueKey('item-2-$march')));
      await settle(tester);
      expect(model.opened, [march]);
      await leave(tester);
      semantics.dispose();
    });

    testWidgets('a screen reader says which appearance is chosen', (tester) async {
      final semantics = tester.ensureSemantics();
      await show(tester);
      await tester.tap(find.byKey(const ValueKey('account')));
      await settle(tester);
      Matcher choice({required bool chosen}) => isSemantics(isButton: true, isSelected: chosen, hasTapAction: true);
      expect(tester.getSemantics(find.bySemanticsLabel('As the system')), choice(chosen: true));
      expect(tester.getSemantics(find.bySemanticsLabel('Dark')), choice(chosen: false));
      expect(find.bySemanticsLabel('Show licences'), findsOne, reason: 'its heading is not part of its name');
      await leave(tester);
      semantics.dispose();
    });

    testWidgets('a screen reader turns pages, and nothing goes away under it', (tester) async {
      final semantics = tester.ensureSemantics();
      addTearDown(tester.platformDispatcher.clearAllTestValues);
      tester.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(
        accessibleNavigation: true,
      );
      await show(tester);
      await openFirst(tester);
      await tester.pump(const Duration(seconds: 10));
      expect(find.byKey(const ValueKey('next-page')), findsOneWidget, reason: 'the buttons stay');

      SemanticsNode sheet() => tester.getSemantics(find.bySemanticsLabel('Marsch, Trompete 1'));
      expect(sheet().value, 'Page 1 of 3');
      tester.semantics.performAction(find.semantics.byLabel('Marsch, Trompete 1'), SemanticsAction.increase);
      await settle(tester);
      expect(sheet().value, 'Page 2 of 3');
      tester.semantics.performAction(find.semantics.byLabel('Marsch, Trompete 1'), SemanticsAction.tap);
      await settle(tester);
      expect(sheet().value, 'Page 2 of 3', reason: 'a tap with no place turns nothing');
      tester.semantics.performAction(find.semantics.byLabel('Marsch, Trompete 1'), SemanticsAction.decrease);
      await settle(tester);
      expect(sheet().value, 'Page 1 of 3');
      await leave(tester);
      semantics.dispose();
    });
  });
}
