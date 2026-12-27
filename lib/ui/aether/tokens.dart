import 'package:flutter/widgets.dart';
import 'package:prism_ui/prism_ui.dart';

/// Design tokens for the Aether iOS 26 Liquid Glass visual system.
@immutable
class AetherGlassPalette {
  const AetherGlassPalette({
    required this.isDark,
    required this.pureBlack,
    required this.canvasBase,
    required this.ambientPrimary,
    required this.ambientSecondary,
    required this.cardGradientTop,
    required this.cardGradientBottom,
    required this.activeCardTint,
    required this.insetFill,
    required this.rimHighlight,
    required this.rimMid,
    required this.rimShadow,
    required this.activeRim,
    required this.hairline,
    required this.pillTrack,
    required this.pillThumb,
    required this.cardShadows,
    required this.floatingShadows,
  });

  factory AetherGlassPalette.of(
    BuildContext context, {
    bool active = false,
  }) {
    final scheme = context.colorScheme;
    final dark = scheme.brightness == Brightness.dark;
    final pureBlack = dark && scheme.surface == Colors.black;
    final primary = scheme.primary;
    if (dark) {
      return AetherGlassPalette(
        isDark: true,
        pureBlack: pureBlack,
        canvasBase: pureBlack ? Colors.black : const Color(0xFF0A1225),
        ambientPrimary: active
            ? Color.lerp(
                primary,
                const Color(0xFF188AFF),
                .65,
              )!.withValues(alpha: .23)
            : primary.withValues(alpha: 0.11),
        ambientSecondary: active
            ? const Color(0xFF7576FF).withValues(alpha: 0.15)
            : const Color(0xFF6366F1).withValues(alpha: 0.08),
        cardGradientTop: pureBlack
            ? const Color(0xD6181B22)
            : const Color(0xF21A2843),
        cardGradientBottom: pureBlack
            ? const Color(0xC20E1015)
            : const Color(0xED121F36),
        activeCardTint: primary.withValues(alpha: 0.14),
        insetFill: pureBlack
            ? const Color(0xB820242E)
            : const Color(0x99304365),
        rimHighlight: const Color(0x47FFFFFF),
        rimMid: const Color(0x1EFFFFFF),
        rimShadow: const Color(0x0DFFFFFF),
        activeRim: primary.withValues(alpha: 0.65),
        hairline: const Color(0x1FFFFFFF),
        pillTrack: pureBlack
            ? const Color(0xB8181C24)
            : const Color(0xB30D1930),
        pillThumb: pureBlack
            ? const Color(0xE82A303D)
            : const Color(0xE6293349),
        cardShadows: const [
          BoxShadow(
            color: Color(0x52000000),
            offset: Offset(0, 10),
            blurRadius: 24,
            spreadRadius: -8,
          ),
        ],
        floatingShadows: const [
          BoxShadow(
            color: Color(0x88000000),
            offset: Offset(0, 12),
            blurRadius: 28,
            spreadRadius: -4,
          ),
        ],
      );
    }
    return AetherGlassPalette(
      isDark: false,
      pureBlack: false,
      canvasBase: const Color(0xFFEDF4FF),
      ambientPrimary: active
          ? Color.lerp(
              primary,
              const Color(0xFF37DBFF),
              .68,
            )!.withValues(alpha: .21)
          : primary.withValues(alpha: 0.08),
      ambientSecondary: active
          ? const Color(0xFF898CFF).withValues(alpha: 0.17)
          : const Color(0xFF818CF8).withValues(alpha: 0.07),
      cardGradientTop: const Color(0xFAFFFFFF),
      cardGradientBottom: const Color(0xE8FAFCFF),
      activeCardTint: primary.withValues(alpha: 0.08),
      insetFill: const Color(0xB5EAF1FB),
      rimHighlight: const Color(0xFAFFFFFF),
      rimMid: const Color(0xB8FFFFFF),
      rimShadow: const Color(0x280F172A),
      activeRim: primary.withValues(alpha: 0.45),
      hairline: const Color(0x1A0F172A),
      pillTrack: const Color(0xDBE7EFFB),
      pillThumb: const Color(0xFAFFFFFF),
      cardShadows: const [
        BoxShadow(
          color: Color(0x09205291),
          offset: Offset(0, 2),
          blurRadius: 6,
        ),
        BoxShadow(
          color: Color(0x10275389),
          offset: Offset(0, 12),
          blurRadius: 28,
          spreadRadius: -8,
        ),
      ],
      floatingShadows: const [
        BoxShadow(
          color: Color(0x1C0F172A),
          offset: Offset(0, 10),
          blurRadius: 28,
          spreadRadius: -4,
        ),
        BoxShadow(
          color: Color(0x0F0F172A),
          offset: Offset(0, 2),
          blurRadius: 6,
        ),
      ],
    );
  }

  final bool isDark;
  final bool pureBlack;
  final Color canvasBase;
  final Color ambientPrimary;
  final Color ambientSecondary;
  final Color cardGradientTop;
  final Color cardGradientBottom;
  final Color activeCardTint;
  final Color insetFill;
  final Color rimHighlight;
  final Color rimMid;
  final Color rimShadow;
  final Color activeRim;
  final Color hairline;
  final Color pillTrack;
  final Color pillThumb;
  final List<BoxShadow> cardShadows;
  final List<BoxShadow> floatingShadows;
}

/// Curated Apple iOS Settings & Control Center icon badge palettes.
abstract final class AetherBadgeColors {
  static const blue = (Color(0xFF38A5FF), Color(0xFF007AFF));
  static const cyan = (Color(0xFF47D7FF), Color(0xFF0EA5E9));
  static const indigo = (Color(0xFF818CF8), Color(0xFF5856D6));
  static const violet = (Color(0xFFC084FC), Color(0xFFAF52DE));
  static const emerald = (Color(0xFF4ADE80), Color(0xFF34C759));
  static const teal = (Color(0xFF2DD4BF), Color(0xFF14B8A6));
  static const orange = (Color(0xFFFFB340), Color(0xFFFF9500));
  static const rose = (Color(0xFFFF6B8A), Color(0xFFFF2D55));
  static const slate = (Color(0xFF94A3B8), Color(0xFF64748B));
}

abstract final class AetherRadius {
  static const double hero = 30;
  static const double card = 24;
  static const double tile = 20;
  static const double pill = 1000;
  static const double chip = 14;
  static const double badge = 10;
}
