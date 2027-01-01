// SPDX-License-Identifier: MIT
import 'dart:ui';

import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter/rendering.dart' show CustomPainter;

import '../api/api.g.dart';

/// What is written on a part: by whoever plays it, and by the leaders of the ensembles they play it in.
class Markings {
  const Markings(this.layers, {this.old = false});

  final List<LayerView> layers;

  /// The server has newer ones, but cannot be reached.
  final bool old;

  /// Whether leaders wrote anything.
  bool get byLeaders =>
      layers.any((layer) => layer.ensemble != null && layer.pages.values.any((page) => page.isNotEmpty));

  /// The strokes on a page, counted from 0, in the order they lie on each other: one's own are on top of the leaders'.
  List<Stroke> on(int page, {required bool leaders}) => [
    if (leaders)
      for (final layer in layers)
        if (layer.ensemble != null) ...?layer.pages[page + 1],
    for (final layer in layers)
      if (layer.ensemble == null) ...?layer.pages[page + 1],
  ];
}

/// Draws strokes over a page. Their places and widths are shares of it, so they fit at every size.
class MarkingsPainter extends CustomPainter {
  const MarkingsPainter(this.strokes);

  final List<Stroke> strokes;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.clipRect(Offset.zero & size);
    for (final stroke in strokes) {
      final points = [
        for (final point in stroke.points)
          if (point case [final x, final y, ...] when x.isFinite && y.isFinite) Offset(x * size.width, y * size.height),
      ];
      if (points.isEmpty) continue;
      final width = stroke.width * size.width;
      final paint = Paint()
        ..color = colourOf(stroke)
        ..strokeWidth = width
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round;
      if (points.length == 1) {
        canvas.drawCircle(points.single, width / 2, paint);
      } else {
        // As one path: where a highlighter crosses itself it does not get darker.
        canvas.drawPath(_line(points), paint..style = PaintingStyle.stroke);
      }
    }
  }

  /// A line through the middles between the points, bent at the points, so that it has no corners.
  static Path _line(List<Offset> points) {
    final path = Path()..moveTo(points.first.dx, points.first.dy);
    for (var i = 1; i < points.length - 1; i++) {
      final middle = (points[i] + points[i + 1]) / 2;
      path.quadraticBezierTo(points[i].dx, points[i].dy, middle.dx, middle.dy);
    }
    return path..lineTo(points.last.dx, points.last.dy);
  }

  /// `#rrggbb`; the music stays readable under a highlighter.
  static Color colourOf(Stroke stroke) {
    final hex = RegExp(r'^#([0-9a-fA-F]{6})$').firstMatch(stroke.colour)?[1];
    final colour = Color(0xFF000000 | (hex == null ? 0 : int.parse(hex, radix: 16)));
    return stroke.tool == StrokeTool.highlighter ? colour.withValues(alpha: 0.35) : colour;
  }

  @override
  bool shouldRepaint(MarkingsPainter old) => !listEquals(old.strokes, strokes);
}
