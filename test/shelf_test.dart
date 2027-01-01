// SPDX-License-Identifier: MIT
import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:notenwart/api/api.g.dart';
import 'package:notenwart/api/transport.dart';
import 'package:notenwart/app/shelf.dart';

import 'support.dart';

void main() {
  final server = Uri.parse('https://noten.example.org');
  late Directory root;
  late Shelf shelf;
  setUp(() async {
    root = Directory.systemTemp.createTempSync('notenwart-test-');
    shelf = await Shelf.open(root, server, tim);
  });
  tearDown(() => root.deleteSync(recursive: true));

  Future<void> fetch(MyPart part, File to) => to.writeAsString('%PDF ${part.id}');
  Future<int> update(List<Map<String, Object?>> music, {Future<void> Function(MyPart, File)? by}) =>
      shelf.update(library: 'Notenschrank', music: read(music), fetch: by ?? fetch);
  MyPart one(List<Map<String, Object?>> music) => read(music).first.works.first.parts.first;

  test('keeps the parts of the ensembles chosen, and no others', () async {
    await update(someMusic());
    expect(pdfs(root), isEmpty);
    await shelf.choose(band, true);
    await update(someMusic());
    expect(pdfs(root), hasLength(2));
    expect(pdfs(root).where((name) => name.startsWith(hymn)), isEmpty);

    // Also after a new start.
    final again = await Shelf.open(root, server, tim);
    expect(again.chosen, {band});
    expect(again.list!.music.single.works, hasLength(2));
    expect(again.has(one(someMusic())), isTrue);

    await shelf.choose(band, false);
    await update(someMusic());
    expect(pdfs(root), isEmpty);
  });

  test('fetches a part anew when it changed, and lets go of the old one after that', () async {
    await shelf.choose(band, true);
    await update(someMusic());
    final changed = someMusic()
      ..first = ensemble(band, 'Blaskapelle', {'Marsch': part(march, at: '2026-12-02T10:00:00Z')});
    await expectLater(
      update(changed, by: (_, _) => throw const NoAnswer(Trouble.unreachable)),
      throwsA(isA<NoAnswer>()),
    );
    expect(shelf.has(one(changed)), isFalse);
    expect(shelf.has(one(changed), anyVersion: true), isTrue);
    await update(changed);
    expect(shelf.has(one(changed)), isTrue);
    expect(pdfs(root), hasLength(1));
  });

  test('a part that is not one\'s own any more goes before anything is fetched', () async {
    await shelf.choose(band, true);
    await update(someMusic());
    await expectLater(
      update([
        ensemble(band, 'Blaskapelle', {'Neu': part(hymn)}),
      ], by: (_, _) => throw const NoAnswer(Trouble.unreachable)),
      throwsA(isA<NoAnswer>()),
    );
    expect(pdfs(root), isEmpty);
  });

  test('nothing is written once it was cleared', () async {
    // The download writes while the folder is being deleted: many times, since they rarely meet.
    for (var i = 0; i < 100; i++) {
      root.deleteSync(recursive: true);
      root.createSync();
      shelf = await Shelf.open(root, server, tim);
      await shelf.choose(band, true);
      final begun = Completer<void>();
      final go = Completer<void>();
      final updating = update(
        someMusic(),
        by: (part, to) async {
          if (!begun.isCompleted) begun.complete();
          await go.future;
          await to.parent.create(recursive: true);
          await to.writeAsString('%PDF');
        },
      );
      final failed = expectLater(updating, throwsA(isA<ShelfGone>()));
      await begun.future;
      final clearing = shelf.clear();
      go.complete();
      await clearing;
      await failed;
      expect(pdfs(root), isEmpty);
      expect(shelf.chosen, {band});
    }
  });

  test('another account finds nothing of the one before', () async {
    await shelf.choose(band, true);
    await update(someMusic());
    final other = await Shelf.open(root, server, hana);
    expect(pdfs(root), isEmpty);
    expect(other.chosen, isEmpty);
    expect(Directory('${root.path}/accounts').listSync(), hasLength(1));
  });

  test('ids that lead out of the folder are not taken', () async {
    await expectLater(Shelf.open(root, server, '../../x'), throwsA(isA<NoAnswer>()));
    await shelf.choose(band, true);
    await expectLater(
      update([
        ensemble(band, 'B', {'X': part('../../../x')}),
      ]),
      throwsA(isA<NoAnswer>()),
    );
    expect(pdfs(root), isEmpty);
  });

  test('half a download and what was only looked at are gone after a start', () async {
    final folder = Directory('${root.path}/accounts').listSync().single.path;
    File('$folder/parts/${march}_1.pdf.new').writeAsStringSync('%P');
    (await shelf.passing(one(someMusic()))).writeAsStringSync('%PDF');
    expect(pdfs(root), hasLength(2));
    await Shelf.open(root, server, tim);
    expect(pdfs(root), isEmpty);
  });
}
