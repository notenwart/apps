// SPDX-License-Identifier: MIT
import 'package:flutter_test/flutter_test.dart';
import 'package:notenwart/api/api.g.dart';
import 'package:notenwart/app/pieces.dart';

import 'support.dart';

MyWork _work(String title, List<String> labels) => MyWork.fromJson({
  'id': title,
  'title': title,
  'composer': 'Mara Lindqvist',
  'arranger': null,
  'parts': [for (final label in labels) part('$title $label', label: label)],
});

ProgrammeView _programme(String? date) => ProgrammeView.fromJson({
  'id': 'p',
  'ensemble': 'e',
  'name': 'Konzert',
  'date': date,
  'items': <Object?>[],
  'notes': null,
  'start_time': null,
  'venue': null,
});

void main() {
  test('goes through the pieces with the same part where there is one', () {
    final works = [
      _work('A', ['Horn', 'Direktion']),
      _work('B', []),
      _work('C', ['Horn']),
      _work('D', ['Horn', 'Direktion']),
    ];
    final (pieces, place) = piecesFrom(works, at: 3, part: works[3].parts.last);
    expect(place, 2);
    expect([for (final one in pieces) one.part.id], ['A Direktion', 'C Horn', 'D Direktion']);
  });

  test('a programme is over on the day after it', () {
    final today = DateTime(2026, 12, 31, 23, 30);
    expect(isOver(_programme('2026-12-31'), today), isFalse);
    expect(isOver(_programme('2026-12-30'), today), isTrue);
    expect(isOver(_programme(null), today), isFalse);
  });

  test('finds a work by title, people and part, every word', () {
    final work = _work('Marsch der Laternen', ['Trompete 1']);
    expect(isFound(work, 'laternen'), isTrue);
    expect(isFound(work, 'trompete mara'), isTrue);
    expect(isFound(work, 'marsch tuba'), isFalse);
  });
}
