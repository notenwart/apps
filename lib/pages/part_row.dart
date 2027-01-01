// SPDX-License-Identifier: MIT
import 'package:kernoid_ui/ui.dart';

import '../api/api.g.dart';
import '../app/model.dart';
import '../l10n/texts.dart';
import 'bar.dart';

/// A part of a work in a list: tapped, it opens. Without a connection only what is on the device does.
class PartRow extends StatelessWidget {
  const PartRow({
    super.key,
    required this.model,
    required this.work,
    required this.part,
    required this.onTap,
    this.note,
    this.leading,
  });

  final AppModel model;
  final MyWork work;
  final MyPart part;
  final VoidCallback onTap;

  /// More to say about it: how long it takes, what the programme says.
  final String? note;
  final Widget? leading;

  @override
  Widget build(BuildContext context) {
    final t = Texts.of(context);
    final k = context.k;
    final can = model.canOpen(part);
    final kept = model.isKept(part);
    final large = largeText(context);
    final line = [?work.composer ?? work.arranger, part.label, t.pageCount(part.pages), ?note].join(' · ');
    return Semantics(
      button: true,
      enabled: can,
      child: KListRow(
        leading: leading ?? Icon(KIcons.fileText, color: can ? k.accentSmall : k.faint),
        // Quieter if it does not open, but still to be read.
        title: Text(
          work.title,
          maxLines: large ? 4 : null,
          style: can ? null : TextStyle(color: k.muted, fontWeight: FontWeight.w400),
        ),
        subtitle: Text(can ? line : '$line · ${t.needsConnection}', maxLines: large ? 6 : null),
        trailing: kept ? Icon(KIcons.hardDrive, size: 16, color: k.muted, semanticLabel: t.onDevice) : null,
        divider: true,
        onTap: can ? onTap : null,
      ),
    );
  }
}
