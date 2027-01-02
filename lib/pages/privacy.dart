// SPDX-License-Identifier: MIT
import 'package:kernoid_ui/ui.dart';

import '../l10n/texts.dart';
import 'bar.dart';

/// What the app sends where and keeps, in words that whoever uses it can check. It changes with what the app does.
/// OPEN: the link to the privacy policy, which has no address yet.
class PrivacyPage extends StatelessWidget {
  const PrivacyPage({super.key, this.local = false});

  /// Whether the app can have notenwart on this computer.
  final bool local;

  @override
  Widget build(BuildContext context) {
    final t = Texts.of(context);
    return KScaffold(
      topBar: PageBar(title: t.privacy),
      body: ListView(
        padding: EdgeInsets.fromLTRB(16, 16, 16, 24 + MediaQuery.paddingOf(context).bottom),
        children: [
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 760),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final (title, text) in [
                    (t.privacyNetwork, t.privacyNetworkText),
                    (t.privacyDevice, t.privacyDeviceText),
                    (t.privacyEnd, t.privacyEndText),
                    (t.privacyServer, t.privacyServerText),
                    if (local) (t.onThisComputer, t.privacyLocalText),
                  ])
                    apart(
                      KSection(
                        title: title,
                        child: Text(text, style: KText.body(context.k)),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
