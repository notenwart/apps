// SPDX-License-Identifier: MIT
import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:notenwart/api/api.g.dart';
import 'package:notenwart/api/transport.dart';
import 'package:notenwart/app/sealed.dart';
import 'package:notenwart/app/shelf.dart';

import 'support.dart';

void main() {
  final server = Uri.parse('https://noten.example.org');
  late Directory root;
  late Shelf shelf;
  late FakeSealing sealing;

  // Asked for what is written on which parts.
  final asked = <String>[];
  Exception? noMarkings;

  Future<Shelf> open({String account = tim, String key = 'the key'}) => Shelf.open(root, server, account, key: key);
  setUp(() async {
    Sealing.instance = sealing = FakeSealing();
    asked.clear();
    noMarkings = null;
    root = Directory.systemTemp.createTempSync('notenwart-test-');
    shelf = await open();
  });
  tearDown(() => root.deleteSync(recursive: true));

  Future<void> fetch(MyPart part, Future<Receiver> Function() to) => put(to, '%PDF ${part.id}');
  Future<List<LayerView>> fetchMarkings(MyPart part) async {
    asked.add(part.id);
    if (noMarkings case final no?) throw no;
    return [for (final layer in someMarkings()) LayerView.fromJson(layer)];
  }

  Future<String> content(MyPart part) async => utf8.decode(await sealing.read(shelf.file(part)!));
  Directory home() => Directory('${root.path}/accounts').listSync().single as Directory;
  Future<int> update(
    List<Map<String, Object?>> music, {
    Future<void> Function(MyPart, Future<Receiver> Function())? by,
  }) => shelf.update(library: 'Notenschrank', music: read(music), fetch: by ?? fetch, fetchMarkings: fetchMarkings);
  MyPart one(List<Map<String, Object?>> music) => read(music).first.works.first.parts.first;

  test('keeps the parts of the ensembles chosen, and no others', () async {
    await update(someMusic());
    expect(partsIn(root), isEmpty);
    await shelf.choose(band, true);
    await update(someMusic());
    expect(partsIn(root), hasLength(2));
    expect(partsIn(root).where((name) => name.startsWith(hymn)), isEmpty);

    // Also after a new start.
    final again = await open();
    expect(again.chosen, {band});
    expect(again.list!.music.single.works, hasLength(2));
    expect(again.has(one(someMusic())), isTrue);

    await shelf.choose(band, false);
    await update(someMusic());
    expect(partsIn(root), isEmpty);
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
    expect(partsIn(root), hasLength(1));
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
    expect(partsIn(root), isEmpty);
  });

  test('nothing is written once it was cleared', () async {
    // The download writes while the folder is being deleted: many times, since they rarely meet.
    for (var i = 0; i < 100; i++) {
      root.deleteSync(recursive: true);
      root.createSync();
      shelf = await open();
      await shelf.choose(band, true);
      final parts = Directory('${home().path}/parts');
      final begun = Completer<void>();
      final go = Completer<void>();
      final updating = update(
        someMusic(),
        by: (part, to) async {
          if (!begun.isCompleted) begun.complete();
          await go.future;
          await parts.create(recursive: true);
          await put(to, '%PDF');
        },
      );
      final failed = expectLater(updating, throwsA(isA<ShelfGone>()));
      await begun.future;
      final clearing = shelf.clear();
      go.complete();
      await clearing;
      await failed;
      expect(partsIn(root), isEmpty);
      expect(shelf.chosen, {band});
    }
  });

  test('another account finds nothing of the one before', () async {
    await shelf.choose(band, true);
    await update(someMusic());
    final other = await open(account: hana);
    expect(partsIn(root), isEmpty);
    expect(other.chosen, isEmpty);
    expect(Directory('${root.path}/accounts').listSync(), hasLength(1));
  });

  test('ids that lead out of the folder are not taken', () async {
    await expectLater(open(account: '../../x'), throwsA(isA<NoAnswer>()));
    await shelf.choose(band, true);
    await expectLater(
      update([
        ensemble(band, 'B', {'X': part('../../../x')}),
      ]),
      throwsA(isA<NoAnswer>()),
    );
    expect(partsIn(root), isEmpty);
  });

  test('half a download and what was only looked at are gone after a start', () async {
    await shelf.choose(band, true);
    await update(someMusic());
    File('${home().path}/parts/${march}_1.sealed.new').writeAsStringSync('SEA');
    final passing = await shelf.passing(one(someMusic()));
    await put(() => sealing.create(passing), '%PDF');
    expect(partsIn(root), hasLength(4));
    await open();
    expect(partsIn(root), hasLength(2));
  });

  test('nobody can read what is kept, neither the parts nor what is played', () async {
    await shelf.choose(band, true);
    await update(someMusic());
    expect(readable(root), isFalse);
    expect(await content(one(someMusic())), '%PDF $march');
    // A part put in the place of another one does not open.
    final [first, second] = [for (final work in read(someMusic()).first.works) shelf.file(work.parts.single)!];
    first.file.copySync(second.file.path);
    await expectLater(sealing.read(second), throwsA(isA<Unsealable>()));
  });

  test('with another key everything goes but what was chosen, and comes again', () async {
    await shelf.choose(band, true);
    await update(someMusic());
    shelf = await open(key: 'another key');
    expect(shelf.list, isNull);
    expect(shelf.chosen, {band});
    expect(partsIn(root), isEmpty);
    await update(someMusic());
    expect(await content(one(someMusic())), '%PDF $march');
  });

  test('without its list, or with a damaged one, no part is taken for one that opens', () async {
    await shelf.choose(band, true);
    for (final damage in <void Function(File)>[
      (list) => list.deleteSync(),
      (list) => list.writeAsStringSync('SEALED'),
      (list) => list.writeAsStringSync(''),
    ]) {
      await update(someMusic());
      expect(partsIn(root), hasLength(2));
      damage(File('${home().path}/music.sealed'));
      shelf = await open();
      expect(partsIn(root), isEmpty);
    }
  });

  test('a list of another version of the app costs nobody their parts', () async {
    await shelf.choose(band, true);
    await update(someMusic());
    final list = SealedFile(File('${home().path}/music.sealed'), about: 'music', key: 'the key');
    for (final other in ['{"songs": []}', 'no JSON']) {
      await put(() => sealing.create(list), other);
      shelf = await open();
      expect(shelf.list, isNull);
      expect(shelf.has(one(someMusic())), isTrue);
    }
  });

  List<Map<String, Object?>> marked(String? at) => [
    ensemble(band, 'Blaskapelle', {'Marsch': part(march, marked: at), 'Abendlied': part(lake)}),
  ];

  test('keeps what is written on a part, sealed, and as current as the part', () async {
    await shelf.choose(band, true);
    final first = marked('2026-12-03T10:00:00Z');
    await update(first);
    await update(first);
    expect(asked, [march]);
    expect(readable(root), isFalse);
    shelf = await open();
    final kept = (await shelf.markings(one(first)))!;
    expect(kept.layers.map((layer) => layer.name), [null, 'Blaskapelle']);
    expect(kept.layers.last.pages[2]!.single.points, [
      [0.1, 0.5],
      [0.5, 0.5, 0.7],
      [0.9, 0.5],
    ]);
    expect(kept.old, isFalse);

    // Somebody wrote more: the old ones stay until the new ones are there.
    final more = marked('2026-12-04T10:00:00Z');
    noMarkings = const NoAnswer(Trouble.unreachable);
    await expectLater(update(more), throwsA(isA<NoAnswer>()));
    expect((await shelf.markings(one(more)))!.old, isTrue);
    noMarkings = null;
    await update(more);
    expect((await shelf.markings(one(more)))!.old, isFalse);
    expect(markingsIn(root), hasLength(1));

    // Everything was rubbed out.
    await update(marked(null));
    expect(markingsIn(root), isEmpty);
    expect(await shelf.markings(one(marked(null))), isNull);
  });

  test('what is written on a part goes with the part, the choice and the session', () async {
    final music = marked('2026-12-03T10:00:00Z');
    for (final end in <Future<void> Function()>[
      () => update([
        ensemble(band, 'Blaskapelle', {'Abendlied': part(lake)}),
      ]),
      () async {
        await shelf.choose(band, false);
        await update(music);
      },
      () => shelf.clear(),
      () => shelf.remove(),
      () async => shelf = await open(key: 'another key'),
    ]) {
      shelf = await open();
      await shelf.choose(band, true);
      await update(music);
      expect(markingsIn(root), hasLength(1));
      await end();
      expect(markingsIn(root), isEmpty);
    }
  });

  test('markings that do not come do not hold up the parts, and damaged ones are let go of', () async {
    await shelf.choose(band, true);
    final music = marked('2026-12-03T10:00:00Z');
    noMarkings = const Refused(429);
    expect(await update(music), 1);
    expect(partsIn(root), hasLength(2));
    noMarkings = const Refused(404, code: 'unknown_part');
    expect(await update(music), 0);
    expect(await shelf.markings(one(music)), isNull);
    noMarkings = null;
    await update(music);
    File('${home().path}/markings/${markingsIn(root).single}').writeAsStringSync('SEALED');
    await expectLater(shelf.markings(one(music)), throwsA(isA<Unsealable>()));
    expect(shelf.hasMarkings(one(music)), isFalse);
    await update(music);
    expect(shelf.hasMarkings(one(music)), isTrue);
  });

  group('what an early version kept readable', () {
    late File early;
    setUp(() async {
      await shelf.choose(band, true);
      final parts = '${home().path}/parts';
      early = File('$parts/${march}_${Shelf.versionOf(one(someMusic()))}.pdf')..writeAsStringSync('%PDF $march');
      File('$parts/${lake}_1.pdf').writeAsStringSync('%PDF old');
      File('$parts/${hymn}_1.pdf.new').writeAsStringSync('%PD');
      File('${home().path}/music.json').writeAsStringSync(
        jsonEncode({
          'library': 'Notenschrank',
          'at': '2026-12-31T10:00:00Z',
          'music': [someMusic().first],
        }),
      );
      expect(readable(root), isTrue);
    });

    test('is sealed at the next start, and is there without a connection', () async {
      shelf = await open();
      expect(readable(root), isFalse);
      expect(root.listSync(recursive: true).where((file) => RegExp(r'\.(pdf|json)').hasMatch(file.path)), [
        isA<File>().having((file) => file.path, 'path', endsWith('keep.json')),
      ]);
      expect(shelf.list!.library, 'Notenschrank');
      expect(await content(one(someMusic())), '%PDF $march');
      expect(shelf.has(read(someMusic()).first.works.last.parts.single, anyVersion: true), isTrue);
    });

    test('is sealed to the end after a start that was cut off', () async {
      // The list and one part were done; the list was not deleted yet.
      final list = File('${home().path}/music.json');
      final (text, pdf) = (list.readAsStringSync(), early.readAsStringSync());
      await open();
      list.writeAsStringSync(text);
      early.writeAsStringSync(pdf);
      shelf = await open();
      expect(readable(root), isFalse);
      expect(partsIn(root), hasLength(2));
      expect(await content(one(someMusic())), '%PDF $march');
    });

    test('goes if there is no room to seal it', () async {
      sealing.full = true;
      shelf = await open();
      expect(readable(root), isFalse);
      expect(partsIn(root), isEmpty);
      expect(shelf.chosen, {band});
      sealing.full = false;
      await update(someMusic());
      expect(partsIn(root), hasLength(2));
    });

    test('goes with everything else when nobody is signed in', () async {
      await Shelf.clearAll(root);
      expect(readable(root), isFalse);
      expect(partsIn(root), isEmpty);
    });
  });
}
