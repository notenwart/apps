// SPDX-License-Identifier: MIT
import 'dart:async';

import 'package:kernoid_shell/widgets/states.dart' show EmptyView;
import 'package:kernoid_ui/ui.dart';

import '../api/api.g.dart';
import '../app/model.dart';
import '../app/pieces.dart';
import '../app/words.dart';
import '../l10n/texts.dart';
import 'bar.dart';
import 'part_row.dart';
import 'player.dart';

/// A programme in its order, with breaks and announcements: from any piece on, one plays through it.
class ProgrammePage extends StatelessWidget {
  const ProgrammePage({super.key, required this.model, required this.ensemble, required this.programme});

  final AppModel model;

  /// The ids: what they stand for may change while the page is open.
  final String ensemble;
  final String programme;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: model,
    builder: (context, _) {
      final t = Texts.of(context);
      final mine = model.music?.where((one) => one.ensemble.id == ensemble).firstOrNull;
      final here = mine?.programmes.where((one) => one.id == programme).firstOrNull;
      if (mine == null || here == null) {
        return KScaffold(
          topBar: const PageBar(),
          body: EmptyView(t.programmeGone, icon: KIcons.calendar),
        );
      }
      return KScaffold(
        topBar: PageBar(title: here.name),
        body: ListView(
          padding: EdgeInsets.fromLTRB(16, 16, 16, 24 + MediaQuery.paddingOf(context).bottom),
          children: [
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 760),
                child: apart(
                  Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: _items(context, t, mine, here)),
                ),
              ),
            ),
          ],
        ),
      );
    },
  );

  List<Widget> _items(BuildContext context, Texts t, MyEnsemble mine, ProgrammeView here) {
    final k = context.k;
    final about = programmeText(context, here);
    // One's own works in the programme's order; the same one may be in it twice.
    final works = <MyWork>[];
    final places = <int, int>{};
    for (final (i, item) in here.items.indexed) {
      final work = mine.works.where((one) => one.id == item.work?.id && one.parts.isNotEmpty).firstOrNull;
      if (work == null) continue;
      places[i] = works.length;
      works.add(work);
    }
    var number = 0;
    return [
      if (about.isNotEmpty) Text(about, style: KText.body(k)),
      if (here.notes case final notes? when notes.isNotEmpty) ...[
        const SizedBox(height: 8),
        Text(notes, style: KText.small(k)),
      ],
      const SizedBox(height: 12),
      if (here.items.isEmpty) EmptyView(t.programmeEmpty, icon: KIcons.listChecks),
      for (final (i, item) in here.items.indexed)
        if (item.work case final listed?)
          ...() {
            final leading = SizedBox(
              width: MediaQuery.textScalerOf(context).scale(24),
              child: Text('${++number}', textAlign: TextAlign.center, style: KText.label(k)),
            );
            final minutes = item.durationSeconds == null ? null : t.minutes((item.durationSeconds! / 60).ceil());
            final note = [?minutes, ?item.note].join(' · ');
            final place = places[i];
            if (place == null) {
              return [
                KListRow(
                  leading: leading,
                  title: Text(listed.title, maxLines: largeText(context) ? 4 : null),
                  subtitle: Text(
                    [?listed.composer ?? listed.arranger, t.noPartInWork, if (note != '') note].join(' · '),
                    maxLines: largeText(context) ? 6 : null,
                  ),
                  divider: true,
                ),
              ];
            }
            final work = works[place];
            return [
              for (final part in work.parts)
                PartRow(
                  key: ValueKey('item-$i-${part.id}'),
                  model: model,
                  work: work,
                  part: part,
                  leading: leading,
                  note: note.isEmpty ? null : note,
                  onTap: () {
                    final (pieces, start) = piecesFrom(works, at: place, part: part);
                    unawaited(
                      Navigator.of(context).push(
                        KPageRoute<void>(
                          builder: (_) => PlayerPage(model: model, pieces: pieces, start: start),
                        ),
                      ),
                    );
                  },
                ),
            ];
          }()
        else
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 10),
            child: Text([?item.label, ?item.note].join(' · '), style: KText.label(k)),
          ),
    ];
  }
}
