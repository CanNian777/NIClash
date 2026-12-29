import 'dart:ui' show lerpDouble;

import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/enum/enum.dart';
import 'package:fl_clash/models/models.dart';
import 'package:fl_clash/providers/providers.dart';
import 'package:fl_clash/ui/icons/icons.dart';
import 'package:fl_clash/ui/ui.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

bool _dashboardIsVisible(WidgetRef ref) => ref.watch(
  shownPageLabelProvider.select((page) => page == PageLabel.dashboard),
);

const aetherSidebarCompactWidth = 56.0;
const aetherSidebarExpandedWidth = 220.0;

/// Top brand plaque inside the floating Liquid Glass desktop sidebar.
///
/// Lays out expanded labels in a fixed-width [OverflowBox] clipped to the
/// animating sidebar pane, matching [NavigationSidebar]'s zero-reflow motion.
class AetherSidebarBrandHeader extends ConsumerWidget {
  const AetherSidebarBrandHeader({
    super.key,
    required this.progress,
    required this.onTap,
  });

  /// 0.0 when collapsed, 1.0 when expanded.
  final double progress;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Keep the navigation targets fixed when switching pages.
    final dashboard = _dashboardIsVisible(ref);
    final isStart = !dashboard && ref.watch(isStartProvider);
    final suspended = isStart && ref.watch(suspendProvider);
    final scheme = context.colorScheme;
    final palette = AetherGlassPalette.of(context, active: isStart);
    final statusColor = isStart && !suspended
        ? scheme.primary
        : scheme.onSurfaceVariant.withValues(alpha: 0.45);
    final statusText = suspended
        ? context.appLocalizations.suspended
        : isStart
        ? context.appLocalizations.running
        : context.appLocalizations.notRunning;
    final labelOpacity = ((progress - 0.35) / 0.65).clamp(0.0, 1.0);
    final outerH = lerpDouble(6, 12, progress)!;
    final innerH = lerpDouble(5, 10, progress)!;
    final innerV = lerpDouble(5, 9, progress)!;
    final avatarSize = lerpDouble(34, 36, progress)!;
    const innerExpandedWidth = aetherSidebarExpandedWidth - 24 - 20;

    final avatar = Container(
      width: avatarSize,
      height: avatarSize,
      decoration: ShapeDecoration(
        shape: AppShape.all(11),
        shadows: [
          BoxShadow(
            color: (isStart ? scheme.primary : const Color(0xFF0F172A))
                .withValues(alpha: isStart ? 0.28 : 0.14),
            blurRadius: 12,
            offset: const Offset(0, 4),
            spreadRadius: -2,
          ),
        ],
      ),
      child: ClipPath(
        clipper: ShapeBorderClipper(
          shape: AppShape.all(11),
          textDirection: Directionality.of(context),
        ),
        child: Image.asset(
          'assets/images/icon.png',
          fit: BoxFit.cover,
          filterQuality: FilterQuality.medium,
        ),
      ),
    );

    return Padding(
      padding: EdgeInsets.fromLTRB(outerH, 12, outerH, 6),
      child: PressSurface(
        fill: palette.insetFill.withValues(
          alpha: (palette.isDark ? 0.52 : 0.62) * progress,
        ),
        shape: AppShape.all(16),
        onPressed: onTap,
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: innerH, vertical: innerV),
          child: SizedBox(
            height: 36,
            child: ClipRect(
              child: OverflowBox(
                alignment: AlignmentDirectional.centerStart,
                minWidth: innerExpandedWidth,
                maxWidth: innerExpandedWidth,
                child: Row(
                  spacing: 10,
                  children: [
                    avatar,
                    Expanded(
                      child: Opacity(
                        opacity: labelOpacity,
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: AlignmentDirectional.centerStart,
                          child: SizedBox(
                            width: innerExpandedWidth - avatarSize - 10,
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              spacing: 2,
                              children: [
                                Text(
                                  appName,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style:
                                      (dashboard
                                              ? AppTextStyle.headline
                                              : AppTextStyle.callout)
                                          .of(context, emphasized: true),
                                ),
                                if (!dashboard)
                                  Row(
                                    spacing: 5,
                                    children: [
                                      DecoratedBox(
                                        decoration: ShapeDecoration(
                                          color: statusColor,
                                          shape: AppShape.circle,
                                        ),
                                        child: const SizedBox.square(
                                          dimension: 6,
                                        ),
                                      ),
                                      Expanded(
                                        child: Text(
                                          statusText,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: AppTextStyle.caption2
                                              .of(context, emphasized: true)
                                              .copyWith(
                                                color: scheme.onSurfaceVariant,
                                              ),
                                        ),
                                      ),
                                    ],
                                  ),
                              ],
                            ),
                          ),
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
    );
  }
}

/// Keep the same navigation hit targets while the sidebar expands. The
/// illustration uses only spare room below the last destination.
class NianSidebarPane extends ConsumerWidget {
  const NianSidebarPane({
    super.key,
    required this.progress,
    required this.itemCount,
    required this.child,
  });
  final double progress;
  final int itemCount;
  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final page = ref.watch(shownPageLabelProvider);
    final showFlight =
        page == PageLabel.proxies ||
        (page == PageLabel.profiles &&
            ref.watch(
              profilesProvider.select((profiles) => profiles.isNotEmpty),
            ));
    final text = MediaQuery.textScalerOf(
      context,
    ).scale(AppTextStyle.subheadline.size);
    final minimum = (itemCount + 1) * (44 + text) + 48;
    final reveal = ((progress - .5) * 2).clamp(0.0, 1.0);
    return LayoutBuilder(
      builder: (context, box) {
        final space = (box.maxHeight - minimum).clamp(0.0, 156.0);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(child: child),
            if (showFlight && reveal > 0 && space >= 96)
              IgnorePointer(
                child: Opacity(
                  opacity: reveal,
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: 14),
                    child: NianSection.flight.art((space - 14) * reveal),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

/// Bottom live telemetry & one-tap power dock inside the floating sidebar.
class AetherSidebarTelemetryDock extends ConsumerWidget {
  const AetherSidebarTelemetryDock({super.key, required this.progress});

  /// 0.0 when collapsed, 1.0 when expanded.
  final double progress;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // The dashboard already owns both the main toggle and the speed graph.
    if (_dashboardIsVisible(ref)) return const SizedBox.shrink();
    final hasProfile = ref.watch(
      profilesProvider.select((state) => state.isNotEmpty),
    );
    final isStart = ref.watch(isStartProvider);
    final suspended = isStart && ref.watch(suspendProvider);
    final traffic = ref.watch(
      trafficsProvider.select((list) => list.list.safeLast(const Traffic())),
    );
    final scheme = context.colorScheme;
    final palette = AetherGlassPalette.of(context, active: isStart);
    final downShow = traffic.down.traffic;
    final upShow = traffic.up.traffic;
    final toggleTooltip = suspended
        ? context.appLocalizations.suspended
        : isStart
        ? context.appLocalizations.stop
        : context.appLocalizations.start;
    final textOpacity = ((progress - 0.4) / 0.6).clamp(0.0, 1.0);
    final outerH = lerpDouble(8, 12, progress)!;

    final powerOrb = Tooltip(
      message: toggleTooltip,
      child: PressSurface(
        fill: !hasProfile
            ? palette.insetFill
            : isStart
            ? scheme.primary
            : scheme.primary.withValues(alpha: palette.isDark ? 0.22 : 0.14),
        shape: AppShape.circle,
        onPressed: hasProfile
            ? () => ref.read(commonActionProvider.notifier).toggleRunning()
            : null,
        child: SizedBox.square(
          dimension: 36,
          child: Center(
            child: suspended
                ? GlyphIcon(
                    AppGlyphs.wifiOff,
                    size: 16,
                    fill: 1,
                    color: !hasProfile
                        ? scheme.onSurfaceVariant.withValues(alpha: 0.45)
                        : isStart
                        ? scheme.onPrimary
                        : scheme.primary,
                  )
                : TweenAnimationBuilder<double>(
                    tween: Tween(end: isStart ? 1.0 : 0.0),
                    duration: const Duration(milliseconds: 280),
                    curve: Curves.easeOutBack,
                    builder: (_, morph, _) => GlyphIcon(
                      AppGlyphs.playPause(morph),
                      size: 16,
                      fill: 1,
                      color: !hasProfile
                          ? scheme.onSurfaceVariant.withValues(alpha: 0.45)
                          : isStart
                          ? scheme.onPrimary
                          : scheme.primary,
                    ),
                  ),
          ),
        ),
      ),
    );

    final showCard = progress > 0.2;
    return Padding(
      padding: EdgeInsets.fromLTRB(outerH, 6, outerH, 12),
      child: DecoratedBox(
        decoration: ShapeDecoration(
          color: palette.insetFill.withValues(
            alpha: (palette.isDark ? 0.65 : 0.72) * progress,
          ),
          shape: AppShape.all(18).copyWith(
            side: showCard
                ? BorderSide(
                    color:
                        (isStart
                                ? scheme.primary.withValues(alpha: 0.34)
                                : palette.rimMid.withValues(alpha: 0.45))
                            .withValues(alpha: progress * 0.4),
                    width: 0.85,
                  )
                : BorderSide.none,
          ),
        ),
        child: Padding(
          padding: EdgeInsets.symmetric(
            horizontal: lerpDouble(2, 10, progress)!,
            vertical: lerpDouble(4, 10, progress)!,
          ),
          child: SizedBox(
            height: 36,
            child: Stack(
              alignment: AlignmentDirectional.centerEnd,
              children: [
                if (textOpacity > 0)
                  Positioned.fill(
                    child: Padding(
                      padding: const EdgeInsetsDirectional.only(end: 44),
                      child: ClipRect(
                        child: OverflowBox(
                          alignment: AlignmentDirectional.centerStart,
                          minWidth: 120,
                          maxWidth: 128,
                          child: Opacity(
                            opacity: textOpacity,
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              spacing: 3,
                              children: [
                                _SpeedChipLine(
                                  glyph: AppGlyphs.arrowDown,
                                  color: scheme.primary,
                                  text: '${downShow.value} ${downShow.unit}/s',
                                ),
                                _SpeedChipLine(
                                  glyph: AppGlyphs.arrowUp,
                                  color: scheme.onSurfaceVariant,
                                  text: '${upShow.value} ${upShow.unit}/s',
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                Align(
                  alignment: AlignmentDirectional.centerEnd,
                  child: powerOrb,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SpeedChipLine extends StatelessWidget {
  const _SpeedChipLine({
    required this.glyph,
    required this.color,
    required this.text,
  });

  final Glyph glyph;
  final Color color;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      spacing: 4,
      children: [
        GlyphIcon(glyph, size: 12, color: color),
        Expanded(
          child: Text(
            text,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTextStyle.caption2
                .of(context, emphasized: true)
                .toTabular
                .copyWith(color: context.colorScheme.onSurface),
          ),
        ),
      ],
    );
  }
}

/// Subtle translucent brand mark in the custom Windows title bar.
class AetherWindowBrandTitle extends ConsumerWidget {
  const AetherWindowBrandTitle({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isStart = ref.watch(isStartProvider) && !ref.watch(suspendProvider);
    final dashboard = _dashboardIsVisible(ref);
    final expanded =
        canExpandSidebar(ref.watch(viewModeProvider)) &&
        ref.watch(appSettingProvider.select((s) => s.sidebarExpanded));
    final mode = dashboard
        ? null
        : ref.watch(patchClashConfigProvider.select((state) => state.mode));
    final scheme = context.colorScheme;
    final palette = AetherGlassPalette.of(context, active: isStart);
    return LayoutBuilder(
      builder: (context, constraints) {
        final showModePill = constraints.maxWidth >= 340;
        return Padding(
          padding: const EdgeInsetsDirectional.only(start: 14),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            spacing: 8,
            children: [
              if (!expanded) ...[
                ClipPath(
                  clipper: ShapeBorderClipper(
                    shape: AppShape.all(5),
                    textDirection: Directionality.of(context),
                  ),
                  child: Image.asset(
                    'assets/images/icon.png',
                    width: 18,
                    height: 18,
                    fit: BoxFit.cover,
                    filterQuality: FilterQuality.medium,
                  ),
                ),
                Text(
                  appName,
                  style: AppTextStyle.footnote
                      .of(context, emphasized: true)
                      .copyWith(color: scheme.onSurface),
                ),
              ],
              if (showModePill && mode != null)
                DecoratedBox(
                  decoration: ShapeDecoration(
                    color: isStart
                        ? scheme.primary.withValues(
                            alpha: palette.isDark ? 0.24 : 0.14,
                          )
                        : palette.insetFill.withValues(alpha: 0.72),
                    shape: AppShape.full,
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 7,
                      vertical: 2,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      spacing: 4,
                      children: [
                        DecoratedBox(
                          decoration: ShapeDecoration(
                            color: isStart
                                ? scheme.primary
                                : scheme.onSurfaceVariant.withValues(
                                    alpha: 0.5,
                                  ),
                            shape: AppShape.circle,
                          ),
                          child: const SizedBox.square(dimension: 5),
                        ),
                        Text(
                          mode.label,
                          style: AppTextStyle.caption2
                              .of(context, emphasized: true)
                              .copyWith(
                                color: isStart
                                    ? scheme.primary
                                    : scheme.onSurfaceVariant,
                              ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}
