// SPDX-License-Identifier: MIT
import 'package:kernoid_ui/ui.dart';

/// Something to know about what is shown, with what can be done about it.
class Notice extends StatelessWidget {
  const Notice(this.text, {super.key, this.bad = false, this.action});

  final String text;

  /// Something went wrong, as opposed to something being so.
  final bool bad;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final k = context.k;
    return Semantics(
      liveRegion: true,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: bad ? k.errorSoft : k.accentSoft,
          borderRadius: BorderRadius.circular(KSize.radiusSmall),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(text, style: KText.body(k)),
            if (action != null) ...[const SizedBox(height: 10), action!],
          ],
        ),
      ),
    );
  }
}
