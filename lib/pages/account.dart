// SPDX-License-Identifier: MIT
import 'dart:async';

import 'package:kernoid_shell/app/appearance.dart';
import 'package:kernoid_shell/kernoid_shell.dart' show LicensesSection;
import 'package:kernoid_ui/ui.dart';

import '../app/login.dart';
import '../app/model.dart';
import '../app/version.dart';
import '../app/words.dart';
import '../l10n/texts.dart';
import 'bar.dart';
import 'manage.dart';
import 'privacy.dart';
import 'sign_in.dart';

/// Who is signed in where and until when, how the app looks, what it is made of.
class AccountPage extends StatelessWidget {
  const AccountPage({super.key, required this.model});

  final AppModel model;

  Future<void> _signOut(BuildContext context) async {
    final t = Texts.of(context);
    if (await confirmAction(context, text: t.signOutSure, confirm: t.signOut, danger: true)) await model.signOut();
  }

  Future<void> _leave(BuildContext context) async {
    final t = Texts.of(context);
    if (await confirmAction(context, text: t.leaveComputerSure, confirm: t.leaveComputer)) {
      await model.leaveThisComputer();
    }
  }

  Widget _thisComputer(BuildContext context, Texts t, Login login) {
    final k = context.k;
    return KSection(
      title: t.onThisComputer,
      icon: KIcons.hardDrive,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(login.name, style: KText.heading(k)),
          const SizedBox(height: 12),
          Text(t.libraryFolder, style: KText.body(k)),
          Text(model.local!.data.path, style: KText.mono(k)),
          Text(t.libraryFolderHint, style: KText.small(k)),
          const SizedBox(height: 14),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              ManageButton(model: model),
              KButton(
                key: const ValueKey('leave-computer'),
                label: t.leaveComputer,
                icon: KIcons.globe,
                onPressed: () => unawaited(_leave(context)),
              ),
            ],
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: model,
    builder: (context, _) {
      final t = Texts.of(context);
      final k = context.k;
      final login = model.login;
      return KScaffold(
        topBar: PageBar(title: t.account),
        body: ListView(
          padding: EdgeInsets.fromLTRB(16, 16, 16, 24 + MediaQuery.paddingOf(context).bottom),
          children: [
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 760),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (login != null && login.local)
                      apart(_thisComputer(context, t, login))
                    else if (login != null)
                      apart(
                        KSection(
                          title: t.signedInAs,
                          icon: KIcons.circleUser,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(login.name, style: KText.heading(k)),
                              Text(login.address, style: KText.body(k)),
                              Text('${login.server}', style: KText.mono(k)),
                              const SizedBox(height: 12),
                              Text(t.signedInUntil(dayText(context, login.expiresAt)), style: KText.body(k)),
                              Text(t.signedInUntilHint, style: KText.small(k)),
                              const SizedBox(height: 14),
                              Wrap(
                                spacing: 10,
                                runSpacing: 10,
                                children: [
                                  KButton(
                                    key: const ValueKey('sign-in-again'),
                                    label: t.signInAgain,
                                    icon: KIcons.refreshCw,
                                    onPressed: () => unawaited(
                                      Navigator.of(context)
                                          .push(KPageRoute<void>(builder: (_) => SignInPage(model: model))),
                                    ),
                                  ),
                                  KButton(
                                    key: const ValueKey('sign-out'),
                                    label: t.signOut,
                                    icon: KIcons.logOut,
                                    tone: KTone.danger,
                                    onPressed: () => unawaited(_signOut(context)),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    apart(
                      KSection(
                        title: t.appearance,
                        icon: KIcons.sunMoon,
                        child: ValueListenableBuilder<KThemeMode>(
                          valueListenable: Appearance.mode,
                          builder: (context, mode, _) => Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              // Not the kit's KSegmented: a screen reader does not learn from it what is chosen, and large
                              // text gets small again in it.
                              for (final (one, name) in [
                                (KThemeMode.system, t.asSystem),
                                (KThemeMode.light, t.light),
                                (KThemeMode.dark, t.dark),
                              ])
                                MergeSemantics(
                                  child: Semantics(
                                    selected: one == mode,
                                    child: KButton(
                                      key: ValueKey('appearance-${one.name}'),
                                      label: name,
                                      tone: one == mode ? KTone.primary : KTone.normal,
                                      onPressed: () => unawaited(Appearance.set(one)),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    apart(
                      KSection(
                        title: t.privacy,
                        icon: KIcons.lock,
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: KButton(
                            key: const ValueKey('privacy'),
                            label: t.privacyNetwork,
                            onPressed: () => unawaited(
                              Navigator.of(context)
                                  .push(KPageRoute<void>(builder: (_) => PrivacyPage(local: model.local != null))),
                            ),
                          ),
                        ),
                      ),
                    ),
                    apart(const LicensesSection()),
                    Text('notenwart · ${t.version(appVersion)}', style: KText.small(k)),
                  ],
                ),
              ),
            ),
          ],
        ),
      );
    },
  );
}
