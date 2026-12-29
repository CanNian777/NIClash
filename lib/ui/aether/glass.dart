import 'dart:ui' as ui;

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:prism_ui/icons/icons.dart';
import 'package:prism_ui/prism_ui.dart';

import 'tokens.dart';
import 'nian.dart';

/// Atmospheric blurred light backdrop inspired by iOS 26 Liquid Glass wallpapers.
class AetherAtmosphereBackground extends StatelessWidget {
  const AetherAtmosphereBackground({
    super.key,
    required this.active,
    required this.child,
  });

  final bool active;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final palette = AetherGlassPalette.of(context, active: active);
    return ColoredBox(
      color: palette.canvasBase,
      child: Stack(
        fit: StackFit.expand,
        children: [
          Positioned.fill(
            child: IgnorePointer(
              child: RepaintBoundary(
                child: TweenAnimationBuilder<Color?>(
                  tween: ColorTween(end: palette.ambientPrimary),
                  duration: const Duration(milliseconds: 520),
                  curve: Curves.easeOutCubic,
                  builder: (_, primaryGlow, _) {
                    return TweenAnimationBuilder<Color?>(
                      tween: ColorTween(end: palette.ambientSecondary),
                      duration: const Duration(milliseconds: 520),
                      curve: Curves.easeOutCubic,
                      builder: (_, secondaryGlow, _) {
                        return CustomPaint(
                          painter: _AtmospherePainter(
                            primary: primaryGlow ?? palette.ambientPrimary,
                            secondary:
                                secondaryGlow ?? palette.ambientSecondary,
                          ),
                        );
                      },
                    );
                  },
                ),
              ),
            ),
          ),
          child,
        ],
      ),
    );
  }
}

class _AtmospherePainter extends CustomPainter {
  const _AtmospherePainter({
    required this.primary,
    required this.secondary,
  });

  final Color primary;
  final Color secondary;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final radius1 = (w * 0.85).clamp(240.0, 560.0);
    final c1 = Offset(w * 0.18, h * 0.04);
    final p1 = Paint()
      ..shader = ui.Gradient.radial(
        c1,
        radius1,
        [primary, primary.withValues(alpha: 0)],
      );
    canvas.drawCircle(c1, radius1, p1);

    final radius2 = (w * 0.78).clamp(220.0, 500.0);
    final c2 = Offset(w * 0.92, h * 0.22);
    final p2 = Paint()
      ..shader = ui.Gradient.radial(
        c2,
        radius2,
        [secondary, secondary.withValues(alpha: 0)],
      );
    canvas.drawCircle(c2, radius2, p2);
  }

  @override
  bool shouldRepaint(_AtmospherePainter oldDelegate) =>
      oldDelegate.primary != primary || oldDelegate.secondary != secondary;
}

/// Core Liquid Glass card with continuous superellipse curvature and specular rim.
class AetherGlassCard extends StatelessWidget {
  const AetherGlassCard({
    super.key,
    required this.child,
    this.radius = AetherRadius.card,
    this.padding = const EdgeInsets.all(18),
    this.active = false,
    this.elevated = false,
    this.sky = false,
    this.tintColor,
    this.onTap,
    this.semanticLabel,
    this.clipBehavior = Clip.antiAlias,
  });

  final Widget child;
  final double radius;
  final EdgeInsetsGeometry padding;
  final bool active;
  final bool elevated;
  final bool sky;
  final Color? tintColor;
  final VoidCallback? onTap;
  final String? semanticLabel;
  final Clip clipBehavior;

  @override
  Widget build(BuildContext context) {
    final palette = AetherGlassPalette.of(context, active: active);
    final shape = AppShape.all(radius);
    final topColor = tintColor != null
        ? Color.alphaBlend(
            tintColor!.withValues(alpha: palette.isDark ? 0.16 : 0.1),
            palette.cardGradientTop,
          )
        : active
        ? Color.alphaBlend(palette.activeCardTint, palette.cardGradientTop)
        : palette.cardGradientTop;
    final bottomColor = tintColor != null
        ? Color.alphaBlend(
            tintColor!.withValues(alpha: palette.isDark ? 0.08 : 0.04),
            palette.cardGradientBottom,
          )
        : palette.cardGradientBottom;

    final body = Padding(padding: padding, child: child);
    final interactive = onTap == null
        ? body
        : PressSurface(
            fill: Colors.transparent,
            shape: shape,
            onPressed: onTap,
            childFills: true,
            child: Semantics(label: semanticLabel, child: body),
          );

    return DecoratedBox(
      decoration: ShapeDecoration(
        shape: shape,
        shadows: elevated ? palette.floatingShadows : palette.cardShadows,
        // Keep the focus and press subtree intact when selection changes.
        image: sky
            ? DecorationImage(
                image: NianBackdrop.image(palette.isDark),
                alignment: Alignment.centerRight,
                fit: BoxFit.cover,
                opacity: active ? .22 : .16,
              )
            : null,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [topColor, bottomColor],
        ),
      ),
      child: CustomPaint(
        foregroundPainter: _SpecularRimPainter(
          radius: radius,
          highlight: active ? palette.activeRim : palette.rimHighlight,
          mid: active
              ? palette.activeRim.withValues(alpha: 0.35)
              : palette.rimMid,
          shadow: palette.rimShadow,
          strokeWidth: active ? 1.25 : 0.95,
        ),
        child: clipBehavior == Clip.none
            ? interactive
            : ClipPath(
                clipper: ShapeBorderClipper(
                  shape: shape,
                  textDirection: Directionality.of(context),
                ),
                clipBehavior: clipBehavior,
                child: interactive,
              ),
      ),
    );
  }
}

class _SpecularRimPainter extends CustomPainter {
  const _SpecularRimPainter({
    required this.radius,
    required this.highlight,
    required this.mid,
    required this.shadow,
    required this.strokeWidth,
  });

  final double radius;
  final Color highlight;
  final Color mid;
  final Color shadow;
  final double strokeWidth;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) {
      return;
    }
    final rect = (Offset.zero & size).deflate(strokeWidth / 2);
    final shape = AppShape.all(radius);
    final path = shape.getOuterPath(rect);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        stops: const [0.0, 0.42, 1.0],
        colors: [highlight, mid, shadow],
      ).createShader(rect);
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(_SpecularRimPainter oldDelegate) =>
      oldDelegate.radius != radius ||
      oldDelegate.highlight != highlight ||
      oldDelegate.mid != mid ||
      oldDelegate.shadow != shadow ||
      oldDelegate.strokeWidth != strokeWidth;
}

/// iOS Settings / Control Center squircle gradient icon badge.
class AetherIconBadge extends StatelessWidget {
  const AetherIconBadge({
    super.key,
    required this.glyph,
    required this.colors,
    this.size = 32,
    this.iconSize,
    this.filled = false,
  });

  final Glyph glyph;
  final (Color, Color) colors;
  final double size;
  final double? iconSize;
  final bool filled;

  @override
  Widget build(BuildContext context) {
    final corner = (size * 0.30).clamp(8.0, 14.0);
    return Container(
      width: size,
      height: size,
      decoration: ShapeDecoration(
        shape: AppShape.all(corner),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [colors.$1, colors.$2],
        ),
        shadows: [
          BoxShadow(
            color: colors.$2.withValues(alpha: 0.32),
            offset: const Offset(0, 3),
            blurRadius: 8,
            spreadRadius: -2,
          ),
        ],
      ),
      child: CustomPaint(
        foregroundPainter: _SpecularRimPainter(
          radius: corner,
          highlight: const Color(0x66FFFFFF),
          mid: const Color(0x1EFFFFFF),
          shadow: const Color(0x00FFFFFF),
          strokeWidth: 0.75,
        ),
        child: Center(
          child: GlyphIcon(
            glyph,
            size: iconSize ?? size * 0.54,
            fill: filled ? 1 : 0,
            color: Colors.white,
          ),
        ),
      ),
    );
  }
}

/// Translucent status pill with optional live indicator dot.
class AetherStatusPill extends StatelessWidget {
  const AetherStatusPill({
    super.key,
    required this.label,
    required this.foreground,
    required this.background,
    this.dot = false,
    this.glyph,
    this.horizontalPadding = 10,
    this.height = 26,
  });

  final String label;
  final Color foreground;
  final Color background;
  final bool dot;
  final Glyph? glyph;
  final double horizontalPadding;
  final double height;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: height,
      padding: EdgeInsets.symmetric(horizontal: horizontalPadding),
      decoration: ShapeDecoration(
        color: background,
        shape: AppShape.full,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 5,
        children: [
          if (dot)
            Container(
              width: 6.5,
              height: 6.5,
              decoration: ShapeDecoration(
                color: foreground,
                shape: AppShape.circle,
                shadows: [
                  BoxShadow(
                    color: foreground.withValues(alpha: 0.65),
                    blurRadius: 6,
                  ),
                ],
              ),
            ),
          if (glyph case final icon?)
            GlyphIcon(icon, size: 13, color: foreground),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTextStyle.caption1
                .of(context, emphasized: true)
                .toTabular
                .copyWith(color: foreground),
          ),
        ],
      ),
    );
  }
}

/// iOS 26 Liquid Glass sliding segmented control with crisp outer rim and smooth damping.
class AetherGlassSegmentedControl<T> extends StatelessWidget {
  const AetherGlassSegmentedControl({
    super.key,
    required this.segments,
    required this.value,
    required this.onChanged,
    this.height = 44,
  });

  final List<({T value, String label, Glyph? glyph})> segments;
  final T value;
  final ValueChanged<T> onChanged;
  final double height;

  @override
  Widget build(BuildContext context) {
    final palette = AetherGlassPalette.of(context);
    final scheme = context.colorScheme;
    final selectedIndex = segments.indexWhere((s) => s.value == value);
    final safeIndex = selectedIndex < 0 ? 0 : selectedIndex;
    final count = segments.length;
    const inset = 3.5;
    const outerShape = AppShape.full;
    final thumbRadius = (height - inset * 2) / 2;

    return DecoratedBox(
      decoration: ShapeDecoration(
        color: palette.pillTrack,
        shape: outerShape,
      ),
      child: CustomPaint(
        foregroundPainter: _SpecularRimPainter(
          radius: height / 2,
          highlight: palette.rimHighlight.withValues(alpha: 0.55),
          mid: palette.rimMid.withValues(alpha: 0.28),
          shadow: palette.rimShadow.withValues(alpha: 0.16),
          strokeWidth: 0.8,
        ),
        child: SizedBox(
          height: height,
          child: Padding(
            padding: const EdgeInsets.all(inset),
            child: ClipPath(
              clipper: ShapeBorderClipper(
                shape: AppShape.full,
                textDirection: Directionality.of(context),
              ),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final itemWidth =
                      count > 0 ? constraints.maxWidth / count : 0.0;
                  return Stack(
                    fit: StackFit.expand,
                    children: [
                      if (count > 0)
                        AnimatedPositioned(
                          duration: const Duration(milliseconds: 240),
                          curve: Curves.easeOutCubic,
                          left: safeIndex * itemWidth,
                          top: 0,
                          bottom: 0,
                          width: itemWidth,
                          child: DecoratedBox(
                            decoration: ShapeDecoration(
                              color: palette.pillThumb,
                              shape: AppShape.full,
                              shadows: [
                                BoxShadow(
                                  color: palette.isDark
                                      ? const Color(0x66000000)
                                      : const Color(0x1A0F172A),
                                  offset: const Offset(0, 2),
                                  blurRadius: 8,
                                  spreadRadius: -2,
                                ),
                              ],
                            ),
                            child: CustomPaint(
                              foregroundPainter: _SpecularRimPainter(
                                radius: thumbRadius,
                                highlight: palette.rimHighlight,
                                mid: palette.rimMid,
                                shadow: palette.rimShadow,
                                strokeWidth: 0.75,
                              ),
                            ),
                          ),
                        ),
                      Row(
                        children: [
                          for (final segment in segments)
                            Expanded(
                              child: GestureDetector(
                                behavior: HitTestBehavior.opaque,
                                onTap: () {
                                  if (segment.value != value) {
                                    HapticFeedback.selectionClick();
                                    onChanged(segment.value);
                                  }
                                },
                                child: SizedBox.expand(
                                  child: Center(
                                    child: Padding(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        spacing: 5,
                                        children: [
                                          if (segment.glyph case final g?)
                                            GlyphIcon(
                                              g,
                                              size: 15,
                                              color: segment.value == value
                                                  ? scheme.primary
                                                  : scheme.onSurfaceVariant,
                                            ),
                                          Flexible(
                                            child: Text(
                                              segment.label,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: AppTextStyle.footnote
                                                  .of(
                                                    context,
                                                    emphasized:
                                                        segment.value == value,
                                                  )
                                                  .copyWith(
                                                    color:
                                                        segment.value == value
                                                        ? scheme.onSurface
                                                        : scheme
                                                              .onSurfaceVariant,
                                                  ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ],
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Sleek iOS luminous capsule progress bar.
class AetherGlassProgressBar extends StatelessWidget {
  const AetherGlassProgressBar({
    super.key,
    required this.value,
    this.color,
    this.height = 7,
    this.gradient,
  });

  final double value;
  final Color? color;
  final double height;
  final Gradient? gradient;

  @override
  Widget build(BuildContext context) {
    final palette = AetherGlassPalette.of(context);
    final scheme = context.colorScheme;
    final fill = color ?? scheme.primary;
    final clamped = value.clamp(0.0, 1.0);
    return Container(
      height: height,
      decoration: ShapeDecoration(
        color: palette.insetFill,
        shape: AppShape.full,
      ),
      child: LayoutBuilder(
        builder: (_, constraints) {
          final width = clamped <= 0
              ? 0.0
              : (constraints.maxWidth * clamped).clamp(
                  height,
                  constraints.maxWidth,
                );
          return Align(
            alignment: AlignmentDirectional.centerStart,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 350),
              curve: Curves.easeOutCubic,
              width: width,
              height: height,
              decoration: ShapeDecoration(
                shape: AppShape.full,
                gradient:
                    gradient ??
                    LinearGradient(
                      colors: [Color.lerp(fill, Colors.white, 0.22)!, fill],
                    ),
                shadows: [
                  BoxShadow(
                    color: fill.withValues(alpha: 0.42),
                    blurRadius: 8,
                    offset: const Offset(0, 1),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

/// Floating circular Liquid Glass action orb (used for the docked power button).
class AetherGlassOrb extends StatelessWidget {
  const AetherGlassOrb({
    super.key,
    required this.size,
    required this.active,
    required this.enabled,
    required this.onTap,
    required this.child,
    this.onLongPress,
    this.tooltip,
  });

  final double size;
  final bool active;
  final bool enabled;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;
  final String? tooltip;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final scheme = context.colorScheme;
    final palette = AetherGlassPalette.of(context, active: active);
    final glassOn = LiquidGlassScope.of(context);

    final baseFill = active
        ? scheme.primary
        : (palette.isDark
              ? const Color(0xD61D2538)
              : const Color(0xEBFFFFFF));

    Widget orb = AnimatedContainer(
      duration: const Duration(milliseconds: 320),
      curve: Curves.easeOutCubic,
      width: size,
      height: size,
      decoration: ShapeDecoration(
        shape: AppShape.circle,
        gradient: active
            ? LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Color.lerp(scheme.primary, Colors.white, 0.20)!,
                  scheme.primary,
                ],
              )
            : LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  baseFill,
                  palette.isDark
                      ? const Color(0xC2131928)
                      : const Color(0xCCF0F4FC),
                ],
              ),
        shadows: [
          if (active)
            BoxShadow(
              color: scheme.primary.withValues(alpha: 0.48),
              blurRadius: 20,
              offset: const Offset(0, 6),
              spreadRadius: -2,
            )
          else
            ...palette.floatingShadows,
        ],
      ),
      child: CustomPaint(
        foregroundPainter: _SpecularRimPainter(
          radius: size / 2,
          highlight: active
              ? const Color(0x99FFFFFF)
              : palette.rimHighlight,
          mid: active ? const Color(0x33FFFFFF) : palette.rimMid,
          shadow: palette.rimShadow,
          strokeWidth: 1.1,
        ),
        child: Center(child: child),
      ),
    );

    if (glassOn && !active) {
      orb = LiquidGlass(
        style: LiquidGlassStyle.pill(scheme),
        shadows: palette.floatingShadows,
        child: SizedBox.square(
          dimension: size,
          child: CustomPaint(
            foregroundPainter: _SpecularRimPainter(
              radius: size / 2,
              highlight: palette.rimHighlight,
              mid: palette.rimMid,
              shadow: palette.rimShadow,
              strokeWidth: 1.0,
            ),
            child: Center(child: child),
          ),
        ),
      );
    }

    final interactive = ElasticPress(
      enabled: enabled,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: enabled
            ? () {
                HapticFeedback.mediumImpact();
                onTap();
              }
            : null,
        onLongPress: enabled && onLongPress != null
            ? () {
                HapticFeedback.heavyImpact();
                onLongPress!();
              }
            : null,
        child: Opacity(opacity: enabled ? 1 : 0.45, child: orb),
      ),
    );

    if (tooltip case final text?) {
      return Tooltip(message: text, child: interactive);
    }
    return interactive;
  }
}

/// Section header styled like Apple iOS 26 uppercase / subtle group titles.
class AetherSectionHeader extends StatelessWidget {
  const AetherSectionHeader({
    super.key,
    required this.title,
    this.trailing,
    this.padding = const EdgeInsets.fromLTRB(4, 6, 4, 8),
  });

  final String title;
  final Widget? trailing;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final scheme = context.colorScheme;
    return Padding(
      padding: padding,
      child: Row(
        children: [
          Expanded(
            child: Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTextStyle.footnote
                  .of(context, emphasized: true)
                  .copyWith(
                    color: scheme.onSurfaceVariant,
                    letterSpacing: 0.2,
                  ),
            ),
          ),
          ?trailing,
        ],
      ),
    );
  }
}
