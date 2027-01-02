// SPDX-License-Identifier: MIT
import 'dart:async';

import 'package:kernoid_ui/ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../app/model.dart';
import '../l10n/texts.dart';

/// Opens an address in the browser of the system, and says whether it did; tests put their own there.
Future<bool> Function(Uri address) openInBrowser = (address) =>
    launchUrl(address, mode: LaunchMode.externalApplication);

/// Opens this computer's notenwart in the browser, signed in: music is added and managed there.
class ManageButton extends StatefulWidget {
  const ManageButton({super.key, required this.model});

  final AppModel model;

  @override
  State<ManageButton> createState() => _ManageButtonState();
}

class _ManageButtonState extends State<ManageButton> {
  bool _busy = false;

  Future<void> _open() async {
    setState(() => _busy = true);
    var opened = false;
    try {
      opened = await openInBrowser(await widget.model.browser());
    } on Exception {
      // Said below.
    }
    if (!mounted) return;
    setState(() => _busy = false);
    final t = Texts.of(context);
    if (!opened) await showNote(context, text: t.manageFailed, close: t.back);
  }

  @override
  Widget build(BuildContext context) => KButton(
    key: const ValueKey('manage'),
    label: Texts.of(context).manage,
    icon: KIcons.externalLink,
    busy: _busy,
    onPressed: _busy ? null : () => unawaited(_open()),
  );
}
