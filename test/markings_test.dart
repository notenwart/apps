// SPDX-License-Identifier: MIT
import 'dart:typed_data';
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:notenwart/api/api.g.dart';
import 'package:notenwart/app/markings.dart';

import 'support.dart';

void main() {
  /// Draws strokes on white paper, and says the colour at a place, in shares of it.
  Future<Color Function(double, double)> draw(List<Map<String, Object?>> strokes) async {
    const size = Size(100, 200);
    final recorder = PictureRecorder();
    final canvas = Canvas(recorder)..drawColor(const Color(0xFFFFFFFF), BlendMode.src);
    MarkingsPainter([for (final one in strokes) Stroke.fromJson(one)]).paint(canvas, size);
    final image = recorder.endRecording().toImageSync(100, 200);
    final ByteData bytes = (await image.toByteData())!;
    return (x, y) {
      final at = ((y * 200).floor() * 100 + (x * 100).floor()) * 4;
      return Color.fromARGB(255, bytes.getUint8(at), bytes.getUint8(at + 1), bytes.getUint8(at + 2));
    };
  }

  const white = Color(0xFFFFFFFF);

  test('a stroke is where it was drawn, as wide as it was drawn', () async {
    final at = await draw([stroke('#0000ff')]);
    expect(at(0.5, 0.5), const Color(0xFF0000FF));
    // A tenth of the width: 10 of 200 down.
    expect(at(0.5, 0.515), const Color(0xFF0000FF));
    expect(at(0.5, 0.54), white);
    expect(at(0.02, 0.5), white);
  });

  test('the music stays readable under a highlighter', () async {
    final at = await draw([stroke('#ffff00', tool: 'highlighter')]);
    expect(at(0.5, 0.5).b, inInclusiveRange(0.5, 0.8));
    expect(at(0.5, 0.5).r, 1);
  });

  test('a dot is a dot, and what makes no sense is not drawn', () async {
    final at = await draw([
      stroke('#ff0000')
        ..['points'] = [
          [0.5, 0.25],
        ],
      stroke('#00ff00')..['points'] = <Object?>[],
      stroke('red')
        ..['points'] = [
          [0.5],
          [0.5, 0.75],
        ],
    ]);
    expect(at(0.5, 0.25), const Color(0xFFFF0000));
    expect(at(0.5, 0.75), const Color(0xFF000000));
    expect(at(0.5, 0.5), white);
  });

  test('one\'s own lie on top of the leaders\'', () {
    final markings = Markings([for (final layer in someMarkings()) LayerView.fromJson(layer)]);
    expect(markings.byLeaders, isTrue);
    expect(markings.on(0, leaders: true).map((one) => one.colour), ['#ff0000', '#0000ff']);
    expect(markings.on(0, leaders: false).map((one) => one.colour), ['#0000ff']);
    expect(markings.on(1, leaders: true).map((one) => one.colour), ['#ff0000']);
    expect(markings.on(5, leaders: true), isEmpty);
  });
}
