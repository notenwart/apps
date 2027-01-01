// SPDX-License-Identifier: MIT
// Whether the brand's colours can be read: WCAG's contrast, 4.5 to 1 for text.
import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:notenwart/brand.dart';

double contrast(Color one, Color other) {
  final a = one.computeLuminance(), b = other.computeLuminance();
  return (math.max(a, b) + 0.05) / (math.min(a, b) + 0.05);
}

void main() {
  for (final (name, k) in [('light', notenwartBrand.light), ('dark', notenwartBrand.dark)]) {
    test('text can be read on every ground, $name', () {
      final grounds = {
        'bg': k.bg,
        'panel': k.panel,
        'surface': k.surface,
        'raised': k.raised,
        'a notice': Color.alphaBlend(k.accentSoft, k.surface),
        'an error': Color.alphaBlend(k.errorSoft, k.surface),
      };
      for (final MapEntry(key: ground, value: colour) in grounds.entries) {
        for (final (what, text) in [('text', k.text), ('muted', k.muted)]) {
          expect(contrast(text, colour), greaterThanOrEqualTo(4.5), reason: '$what on $ground');
        }
      }
      for (final ground in ['bg', 'panel', 'surface', 'raised']) {
        for (final (what, text) in [('faint', k.faint), ('accentSmall', k.accentSmall), ('error', k.error)]) {
          expect(contrast(text, grounds[ground]!), greaterThanOrEqualTo(4.5), reason: '$what on $ground');
        }
      }
      expect(contrast(k.accentText, k.accent), greaterThanOrEqualTo(4.5), reason: 'on a button');
    });
  }
}
