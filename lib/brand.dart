// SPDX-License-Identifier: MIT
import 'package:kernoid_ui/ui.dart';

/// notenwart's look, with the colours of notenwart/brand: navy on paper, or paper on navy, and brass as the accent.
///
/// Brass on paper is too light for small text: there text and icons in the accent take a darker one. Every
/// colour for text has 4.5 to 1 on every ground it is used on (test/brand_test.dart).
final notenwartBrand = KBrand(
  title: (_) => 'notenwart',
  light: KTokens.lightTokens.copyWith(
    bg: _paper,
    panel: const Color(0xFFFAF6ED),
    surface: const Color(0xFFFFFDF8),
    raised: const Color(0xFFF5EFE3),
    hover: const Color(0xFFEFE7D7),
    line: const Color(0xFFE2D9C6),
    lineStrong: const Color(0xFFC9BDA4),
    text: _navy,
    muted: const Color(0xFF515C70),
    faint: const Color(0xFF626A7A),
    accent: _navy,
    accentSoft: const Color(0x26B8862E),
    accentText: _paper,
    accentSmall: const Color(0xFF7D5A1C),
    violet: const Color(0xFF7D5A1C),
  ),
  dark: KTokens.darkTokens.copyWith(
    bg: const Color(0xFF141E31),
    panel: const Color(0xFF17233A),
    surface: _navy,
    raised: const Color(0xFF263654),
    hover: const Color(0xFF2B3C5C),
    line: const Color(0xFF30415F),
    lineStrong: const Color(0xFF4A5C7D),
    text: _paper,
    muted: const Color(0xFFB9BFCB),
    faint: const Color(0xFFA3ACBC),
    accent: _brassLight,
    accentSoft: const Color(0x33D9A441),
    accentText: _navy,
    violet: _brassLight,
  ),
  wordmark: (context, size) => BrandLockup(height: size * 2.4),
);

const _navy = Color(0xFF1D2B45);
const _paper = Color(0xFFF5EFE3);
const _brassLight = Color(0xFFD9A441);

/// The mark with the word mark beside it, as notenwart/brand draws it.
class BrandLockup extends StatelessWidget {
  const BrandLockup({super.key, required this.height});

  final double height;

  @override
  Widget build(BuildContext context) => Image.asset(
    'assets/brand/notenwart-lockup-on-${context.k.dark ? 'dark' : 'light'}-1200.png',
    height: height,
    semanticLabel: 'notenwart',
    filterQuality: FilterQuality.medium,
  );
}
