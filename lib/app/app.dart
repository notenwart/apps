// SPDX-License-Identifier: MIT
import 'dart:async';

import 'package:flutter/services.dart' show SystemUiOverlayStyle;
import 'package:flutter_localizations/flutter_localizations.dart' show GlobalWidgetsLocalizations;
import 'package:kernoid_l10n/l10n/app_localizations.dart';
import 'package:kernoid_shell/app/appearance.dart';
import 'package:kernoid_ui/ui.dart';

import '../brand.dart';
import '../l10n/texts.dart';
import '../pages/music.dart';
import '../pages/notice.dart';
import '../pages/local.dart';
import '../pages/sign_in.dart';
import '../pages/welcome.dart';
import 'model.dart';

class NotenwartApp extends StatefulWidget {
  const NotenwartApp({super.key, required this.model});

  final AppModel model;

  /// Wraps the whole app, so that tests can take a picture of it.
  static const screen = ValueKey('notenwart-screen');

  @override
  State<NotenwartApp> createState() => _NotenwartAppState();
}

class _NotenwartAppState extends State<NotenwartApp> {
  final _home = GlobalKey();
  late final AppLifecycleListener _lifecycle;
  bool _signedIn = false;

  AppModel get _model => widget.model;

  @override
  void initState() {
    super.initState();
    _model.addListener(_changed);
    // Back in front: what was taken away meanwhile goes, what is new comes.
    _lifecycle = AppLifecycleListener(onResume: () => unawaited(_model.refresh()));
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    _model.removeListener(_changed);
    super.dispose();
  }

  void _changed() {
    final signedIn = _model.login != null;
    if (_signedIn && !signedIn) {
      // Nothing of the account stays open: neither a part nor a list.
      final home = _home.currentContext;
      if (home != null) Navigator.of(home).popUntil((route) => route.isFirst);
    }
    _signedIn = signedIn;
  }

  @override
  Widget build(BuildContext context) => RepaintBoundary(
    key: NotenwartApp.screen,
    child: ValueListenableBuilder<KThemeMode>(
      valueListenable: Appearance.mode,
      builder: (context, mode, _) => AnnotatedRegion<SystemUiOverlayStyle>(
        value: _systemBars(context, mode),
        child: KApp(
          onGenerateTitle: (context) => Texts.of(context).appTitle,
          mode: mode,
          brand: notenwartBrand,
          localizationsDelegates: const [Texts.delegate, _KitTexts(), GlobalWidgetsLocalizations.delegate],
          supportedLocales: Texts.supportedLocales,
          home: ListenableBuilder(
            key: _home,
            listenable: _model,
            builder: (context, _) {
              if (_model.starting) return const _Starting();
              if (_model.local?.step != null) return LocalPage(model: _model);
              if (_model.login != null) return MusicPage(model: _model);
              // Whoever was signed in at a server goes on there.
              return _model.local == null || _model.before != null || _model.farewell != null
                  ? SignInPage(model: _model)
                  : WelcomePage(model: _model);
            },
          ),
        ),
      ),
    ),
  );
}

/// While the app finds out who is signed in. That takes no time, unless the system asks the person about its key store.
class _Starting extends StatefulWidget {
  const _Starting();

  @override
  State<_Starting> createState() => _StartingState();
}

class _StartingState extends State<_Starting> {
  bool _slow = false;
  late final _timer = Timer(const Duration(seconds: 4), () => setState(() => _slow = true));

  @override
  void initState() {
    super.initState();
    _timer;
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => KScaffold(
    body: _slow
        ? Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: Padding(padding: const EdgeInsets.all(24), child: Notice(Texts.of(context).waitingKeyStore)),
            ),
          )
        : const KLoading(),
  );
}

/// The clock and the signs of the system at the edges of the screen: dark on the light appearance, light on the dark one. Android
/// draws them light otherwise, and neither system knows when this app is told to look other than the system does.
SystemUiOverlayStyle _systemBars(BuildContext context, KThemeMode mode) {
  final dark = switch (mode) {
    KThemeMode.light => false,
    KThemeMode.dark => true,
    KThemeMode.system => MediaQuery.platformBrightnessOf(context) == Brightness.dark,
  };
  final signs = dark ? Brightness.light : Brightness.dark;
  return SystemUiOverlayStyle(
    statusBarColor: const Color(0x00000000),
    statusBarIconBrightness: signs,
    statusBarBrightness: dark ? Brightness.dark : Brightness.light,
    systemNavigationBarIconBrightness: signs,
  );
}

/// The kit's own words ("Cancel", "Back"). It has them in English and German only: in any other language of this app they
/// are English. OPEN: goes once the kit speaks Polish.
class _KitTexts extends LocalizationsDelegate<AppLocalizations> {
  const _KitTexts();

  @override
  bool isSupported(Locale locale) => true;

  @override
  Future<AppLocalizations> load(Locale locale) =>
      AppLocalizations.delegate.load(AppLocalizations.delegate.isSupported(locale) ? locale : const Locale('en'));

  @override
  bool shouldReload(_KitTexts old) => false;
}
