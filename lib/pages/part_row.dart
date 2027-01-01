// SPDX-License-Identifier: MIT
import 'package:kernoid_ui/ui.dart';

import '../api/api.g.dart';
import '../app/model.dart';
import '../l10n/texts.dart';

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
    final line = [?work.composer ?? work.arranger, part.label, t.pageCount(part.pages), ?note].join(' · ');
    return Semantics(
      button: true,
      enabled: can,
      child: Opacity(
        opacity: can ? 1 : 0.5,
        child: KListRow(
          leading: leading ?? Icon(KIcons.fileText, color: k.accentSmall),
          title: Text(work.title),
          subtitle: Text(line),
          trailing: kept
              ? Icon(KIcons.hardDrive, size: 16, color: k.muted, semanticLabel: t.onDevice)
              : can
              ? null
              : Text(t.needsConnection, style: KText.small(k)),
          divider: true,
          onTap: can ? onTap : null,
        ),
      ),
    );
  }
}
