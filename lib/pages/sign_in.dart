// SPDX-License-Identifier: MIT
import 'dart:async';

import 'package:kernoid_ui/ui.dart';

import '../api/address.dart';
import '../app/model.dart';
import '../app/words.dart';
import '../l10n/texts.dart';
import 'bar.dart';
import 'notice.dart';
import 'privacy.dart';

/// Server, address, password, and the second factor if the account has one.
class SignInPage extends StatefulWidget {
  const SignInPage({super.key, required this.model, this.onBack});

  final AppModel model;

  /// Back to the choice of where the music is, if there is one.
  final VoidCallback? onBack;

  @override
  State<SignInPage> createState() => _SignInPageState();
}

class _SignInPageState extends State<SignInPage> {
  late final _known = widget.model.login ?? widget.model.before;
  late final _server = TextEditingController(text: _known == null ? '' : _shown(_known.server));
  late final _address = TextEditingController(text: _known?.address ?? '');
  final _password = TextEditingController();
  bool _busy = false;
  bool _serverWrong = false;
  Object? _error;

  /// Without `https://`, which goes without saying.
  static String _shown(Uri server) => server.isScheme('https') ? server.authority : '$server';

  @override
  void dispose() {
    _server.dispose();
    _address.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _signIn() async {
    if (_busy) return;
    final server = serverAddress(_server.text);
    setState(() {
      _serverWrong = server == null;
      _error = null;
    });
    if (server == null || _address.text.trim().isEmpty || _password.text.isEmpty) return;
    setState(() => _busy = true);
    try {
      final done = await widget.model.signIn(
        server: server,
        address: _address.text.trim(),
        password: _password.text,
        askCode: _askCode,
      );
      if (!done || !mounted) return;
      _password.clear();
      // Opened on top of the music, to sign in anew before the time is over.
      final navigator = Navigator.of(context);
      if (navigator.canPop()) navigator.popUntil((route) => route.isFirst);
    } catch (error) {
      if (mounted) setState(() => _error = error);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<String?> _askCode(bool wrong) async {
    if (!mounted) return null;
    final t = Texts.of(context);
    return askText(
      context,
      title: t.codeTitle,
      label: t.codeLabel,
      note: wrong ? t.codeWrong : t.codeNote,
      confirm: t.signIn,
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = Texts.of(context);
    final k = context.k;
    final again = Navigator.of(context).canPop();
    final farewell = widget.model.farewell;
    return KScaffold(
      topBar: again ? PageBar(title: t.signInAgain) : null,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 400),
              child: AutofillGroup(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Center(child: KBrandMark(size: 26)),
                    const SizedBox(height: 28),
                    if (farewell != null) ...[
                      Notice(
                        switch (farewell) {
                          Farewell.ended => t.sessionEnded,
                          Farewell.notTold => t.notTold,
                          Farewell.locked => t.locked,
                        },
                        action: farewell == Farewell.locked
                            ? KButton(label: t.tryAgain, onPressed: () => unawaited(widget.model.start()))
                            : null,
                      ),
                      const SizedBox(height: 16),
                    ],
                    Text(t.signInHint, style: KText.small(k)),
                    const SizedBox(height: 16),
                    KTextField(
                      key: const ValueKey('server'),
                      controller: _server,
                      label: t.server,
                      hint: t.serverHint,
                      error: _serverWrong ? t.serverWrong : null,
                      icon: KIcons.globe,
                      keyboardType: TextInputType.url,
                      textInputAction: TextInputAction.next,
                      autocorrect: false,
                      enabled: !_busy,
                    ),
                    const SizedBox(height: 14),
                    KTextField(
                      key: const ValueKey('address'),
                      controller: _address,
                      label: t.address,
                      icon: KIcons.mail,
                      keyboardType: TextInputType.emailAddress,
                      textInputAction: TextInputAction.next,
                      autofillHints: const [AutofillHints.username],
                      autocorrect: false,
                      enabled: !_busy,
                    ),
                    const SizedBox(height: 14),
                    KTextField(
                      key: const ValueKey('password'),
                      controller: _password,
                      label: t.password,
                      icon: KIcons.lock,
                      obscureText: true,
                      textInputAction: TextInputAction.done,
                      autofillHints: const [AutofillHints.password],
                      autocorrect: false,
                      enabled: !_busy,
                      onSubmitted: (_) => _signIn(),
                    ),
                    if (_error case final error?) ...[
                      const SizedBox(height: 16),
                      Notice(signInText(t, error), key: const ValueKey('sign-in-error'), bad: true),
                    ],
                    const SizedBox(height: 20),
                    KButton(
                      key: const ValueKey('sign-in'),
                      label: t.signIn,
                      tone: KTone.primary,
                      busy: _busy,
                      expand: true,
                      onPressed: _busy ? null : _signIn,
                    ),
                    const SizedBox(height: 10),
                    KButton(
                      key: const ValueKey('privacy'),
                      label: t.privacy,
                      tone: KTone.quiet,
                      expand: true,
                      onPressed: () => unawaited(
                        Navigator.of(context)
                            .push(KPageRoute<void>(builder: (_) => PrivacyPage(local: widget.model.local != null))),
                      ),
                    ),
                    if (widget.onBack case final onBack?) ...[
                      const SizedBox(height: 10),
                      KButton(
                        key: const ValueKey('other-place'),
                        label: t.back,
                        icon: KIcons.chevronLeft,
                        tone: KTone.quiet,
                        expand: true,
                        onPressed: _busy ? null : onBack,
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
