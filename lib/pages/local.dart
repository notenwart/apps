// SPDX-License-Identifier: MIT
import 'dart:async';
import 'dart:io';

import 'package:kernoid_ui/ui.dart';

import '../app/local.dart';
import '../app/model.dart';
import '../app/words.dart';
import '../l10n/texts.dart';
import 'notice.dart';

/// While notenwart on this computer is fetched and started: how far it is, what it waits for, or why it did not work. There is
/// always a way on.
class LocalPage extends StatelessWidget {
  const LocalPage({super.key, required this.model});

  final AppModel model;

  @override
  Widget build(BuildContext context) {
    final t = Texts.of(context);
    final k = context.k;
    final local = model.local!;
    final failed = local.step == LocalStep.failed;
    final about = failed ? localDetail(local.trouble) : null;
    return KScaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Center(child: KBrandMark(size: 26)),
                  const SizedBox(height: 28),
                  if (failed) ...[
                    Notice(localText(t, local.trouble), key: const ValueKey('local-failed'), bad: true),
                    if (about != null) ...[const SizedBox(height: 10), Text(about, style: KText.mono(k))],
                    if (local.keyGone) ...[
                      const SizedBox(height: 12),
                      Text(t.localAnewHint, style: KText.small(k)),
                      const SizedBox(height: 4),
                      Text(local.data.path, style: KText.mono(k)),
                    ],
                  ] else ...[
                    Semantics(
                      liveRegion: true,
                      child: Text(switch (local.step) {
                        LocalStep.fetching => t.localFetching,
                        LocalStep.migrating => t.localMigrating,
                        LocalStep.keyStore => t.localKeyStore,
                        _ => t.localStarting,
                      }, style: KText.body(k)),
                    ),
                    const SizedBox(height: 12),
                    KProgressBar(value: local.step == LocalStep.fetching && local.share > 0 ? local.share : null),
                    if (local.slow && local.step != LocalStep.keyStore) ...[
                      const SizedBox(height: 12),
                      Text(Platform.isMacOS ? t.localSlowMac : t.localSlow, style: KText.small(k)),
                    ],
                  ],
                  const SizedBox(height: 20),
                  if (failed || local.slow) ...[
                    KButton(
                      key: const ValueKey('local-again'),
                      label: t.tryAgain,
                      tone: KTone.primary,
                      expand: true,
                      onPressed: () => unawaited(model.useThisComputer()),
                    ),
                    const SizedBox(height: 10),
                  ],
                  if (failed && local.keyGone) ...[
                    KButton(
                      key: const ValueKey('local-anew'),
                      label: t.localAnew,
                      expand: true,
                      onPressed: () => unawaited(model.beginAnew()),
                    ),
                    const SizedBox(height: 10),
                  ],
                  KButton(
                    key: const ValueKey('local-leave'),
                    label: failed ? t.back : t.cancel,
                    tone: KTone.quiet,
                    expand: true,
                    onPressed: () => unawaited(model.leaveThisComputer()),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
