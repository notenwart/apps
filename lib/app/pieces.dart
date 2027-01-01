// SPDX-License-Identifier: MIT
import '../api/api.g.dart';

/// Something to play: a part of a work.
class Piece {
  const Piece({required this.title, required this.part, this.by});

  Piece.of(MyWork work, MyPart part) : this(title: work.title, part: part, by: work.composer ?? work.arranger);

  final String title;
  final String? by;
  final MyPart part;
}

/// The pieces to go through from one that somebody opened: of every work one part, the one that is labelled as theirs if
/// there is one, else its first. Returns them with the place of the one opened.
(List<Piece>, int) piecesFrom(List<MyWork> works, {required int at, required MyPart part}) {
  final pieces = <Piece>[];
  var place = 0;
  for (final (i, work) in works.indexed) {
    if (i == at) {
      place = pieces.length;
      pieces.add(Piece.of(work, part));
    } else if (work.parts.isNotEmpty) {
      pieces.add(Piece.of(work, work.parts.where((one) => one.label == part.label).firstOrNull ?? work.parts.first));
    }
  }
  return (pieces, place);
}

/// Whether a programme is over: its day is before [today]. One without a day is not.
bool isOver(ProgrammeView programme, DateTime today) {
  final day = DateTime.tryParse(programme.date ?? '');
  return day != null && day.isBefore(DateTime(today.year, today.month, today.day));
}

/// Whether a work is what somebody searches for: every word is in its title, its people or the label of a part.
bool isFound(MyWork work, String search) {
  final text = [
    work.title,
    ?work.composer,
    ?work.arranger,
    for (final part in work.parts) part.label,
  ].join(' ').toLowerCase();
  return search.toLowerCase().split(RegExp(r'\s+')).every(text.contains);
}
