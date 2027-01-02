// SPDX-License-Identifier: MIT
import 'dart:async';

import 'package:kernoid_ui/ui.dart';

import '../app/model.dart';
import '../l10n/texts.dart';
import 'bar.dart';
import 'sign_in.dart';

/// The first start on a desktop: where the music is to be – on this computer, or at a server.
class WelcomePage extends StatefulWidget {
  const WelcomePage({super.key, required this.model});

  final AppModel model;

  @override
  State<WelcomePage> createState() => _WelcomePageState();
}

class _WelcomePageState extends State<WelcomePage> {
  final _name = TextEditingController();
  late final _again = widget.model.local!.hasLibrary;
  late final _needed = widget.model.local!.needed();
  bool _server = false;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  void _here() {
    final name = _name.text.trim();
    if (!_again && name.isEmpty) return;
    unawaited(
      widget.model.useThisComputer(name: _again ? null : name, library: _again ? null : Texts.of(context).myMusic),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_server) return SignInPage(model: widget.model, onBack: () => setState(() => _server = false));
    final t = Texts.of(context);
    final k = context.k;
    final local = widget.model.local!;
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
                  Semantics(header: true, child: Text(t.whereMusic, style: KText.heading(k))),
                  const SizedBox(height: 16),
                  apart(
                    KSection(
                      title: t.onThisComputer,
                      icon: KIcons.hardDrive,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(_again ? t.onThisComputerAgain : t.onThisComputerHint, style: KText.body(k)),
                          if (!_again) ...[
                            const SizedBox(height: 14),
                            KTextField(
                              key: const ValueKey('name'),
                              controller: _name,
                              label: t.yourName,
                              icon: KIcons.circleUser,
                              textInputAction: TextInputAction.done,
                              autofillHints: const [AutofillHints.name],
                              onChanged: (_) => setState(() {}),
                              onSubmitted: (_) => _here(),
                            ),
                          ],
                          FutureBuilder(
                            future: _needed,
                            builder: (context, needed) => needed.data == true && local.size != null
                                ? Padding(
                                    padding: const EdgeInsets.only(top: 10),
                                    child: Text(
                                      t.willFetch(local.version, (local.size! / 1000000).ceil()),
                                      style: KText.small(k),
                                    ),
                                  )
                                : const SizedBox.shrink(),
                          ),
                          const SizedBox(height: 14),
                          KButton(
                            key: const ValueKey('this-computer'),
                            label: _again ? t.openLibrary : t.setUpHere,
                            tone: KTone.primary,
                            expand: true,
                            onPressed: _again || _name.text.trim().isNotEmpty ? _here : null,
                          ),
                        ],
                      ),
                    ),
                  ),
                  apart(
                    KSection(
                      title: t.atServer,
                      icon: KIcons.globe,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(t.atServerHint, style: KText.body(k)),
                          const SizedBox(height: 14),
                          KButton(
                            key: const ValueKey('at-server'),
                            label: t.connectServer,
                            expand: true,
                            onPressed: () => setState(() => _server = true),
                          ),
                        ],
                      ),
                    ),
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
