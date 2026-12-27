import 'dart:math' as math;

import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/models/models.dart';
import 'package:fl_clash/providers/providers.dart';
import 'package:fl_clash/ui/icons/icons.dart';
import 'package:fl_clash/views/dashboard/layout.dart';
import 'package:fl_clash/views/dashboard/style.dart';
import 'package:fl_clash/widgets/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/widgets.dart';

import 'card.dart';

const _minSpeedScale = 8 * 1024.0;

const _chartBleed = 3.0;

enum TrafficDirection {
  upload,
  download;

  num of(Traffic traffic) => this == upload ? traffic.up : traffic.down;

  Glyph get glyph => this == upload ? AppGlyphs.arrowUp : AppGlyphs.arrowDown;

  Color colorOf(BuildContext context) => this == upload
      ? DashboardColors.of(context).series2
      : context.colorScheme.primary;

  Color glyphColorOf(BuildContext context) => this == upload
      ? context.colorScheme.onSurfaceVariant
      : context.colorScheme.primary;

  String labelOf(BuildContext context) => this == upload
      ? context.appLocalizations.upload
      : context.appLocalizations.download;
}

String _speedUnit(TrafficShow show) => '${show.unit}/s';

class _Figure extends StatelessWidget {
  const _Figure({
    required this.show,
    required this.unit,
    required this.style,
    required this.unitStyle,
  });

  final TrafficShow show;
  final String unit;
  final AppTextStyle style;
  final AppTextStyle unitStyle;

  @override
  Widget build(BuildContext context) {
    return Text.rich(
      TextSpan(
        children: [
          TextSpan(
            text: show.value,
            style: DashboardText.figure(context, style),
          ),
          TextSpan(
            text: ' $unit',
            style: DashboardText.unit(context, unitStyle),
          ),
        ],
      ),
      maxLines: 1,
      overflow: TextOverflow.clip,
    );
  }
}

/// The zero line is the chart's bottom: a card lets the chart bleed past its
/// edge so idle traffic, or none sampled yet, leaves no line.
class _SpeedChart extends StatelessWidget {
  const _SpeedChart({required this.direction, required this.traffics});

  final TrafficDirection direction;
  final FixedList<Traffic> traffics;

  @override
  Widget build(BuildContext context) {
    return LineChart(
      values: [
        for (final traffic in traffics.list) direction.of(traffic).toDouble(),
      ],
      revision: traffics.revision,
      capacity: traffics.maxLength,
      minScale: _minSpeedScale,
      baselineRatio: 1,
      color: direction.colorOf(context),
    );
  }
}

/// The upload or the download on its own desktop card.
class SpeedCard extends ConsumerWidget {
  const SpeedCard({super.key, required this.direction});

  final TrafficDirection direction;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final density = DashboardDensityScope.of(context);
    final compact = density.isCompact;
    final scale = DashboardDensityScope.scaleOf(context);
    final padding = dashboardCardPadding(density);
    final appLocalizations = context.appLocalizations;
    final traffics = ref.watch(trafficsProvider);
    final total = ref.watch(
      totalTrafficProvider.select((state) => direction.of(state)),
    );
    final current = direction.of(traffics.list.safeLast(const Traffic()));
    final peak = traffics.list.fold<num>(
      0,
      (peak, traffic) => math.max(peak, direction.of(traffic)),
    );
    final speed = current.traffic;
    return DashboardCard(
      padding: EdgeInsets.zero,
      semanticLabel: direction.labelOf(context),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          Positioned(
            left: -_chartBleed,
            right: -_chartBleed,
            bottom: -_chartBleed,
            height: compact ? 62 : 88,
            child: RepaintBoundary(
              child: _SpeedChart(direction: direction, traffics: traffics),
            ),
          ),
          Padding(
            padding: padding,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  height: 24 * scale,
                  child: Row(
                    spacing: 8,
                    children: [
                      GlyphIcon(
                        direction.glyph,
                        size: 18,
                        color: direction.glyphColorOf(context),
                      ),
                      Text(
                        direction.labelOf(context),
                        maxLines: 1,
                        style: DashboardText.cardTitle(context),
                      ),
                      Expanded(
                        child: Text(
                          appLocalizations.trafficPeak(
                            '${dashboardTraffic(peak)}/s',
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.end,
                          style: DashboardText.label(context),
                        ),
                      ),
                    ],
                  ),
                ),
                SizedBox(height: compact ? 6 : 10),
                _Figure(
                  show: speed,
                  unit: _speedUnit(speed),
                  style: compact
                      ? AppTextStyle.largeTitle
                      : AppTextStyle.display,
                  unitStyle: AppTextStyle.subheadline,
                ),
                const SizedBox(height: 2),
                Text(
                  appLocalizations.trafficTotal(dashboardTraffic(total)),
                  maxLines: 1,
                  style: DashboardText.label(context),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Upload and download use the same time window and vertical scale.
class NetworkSpeedCard extends ConsumerStatefulWidget {
  const NetworkSpeedCard({super.key});

  @override
  ConsumerState<NetworkSpeedCard> createState() => _NetworkSpeedCardState();
}

class _NetworkSpeedCardState extends ConsumerState<NetworkSpeedCard> {
  var _seconds = trafficSampleLength;

  @override
  Widget build(BuildContext context) {
    final density = DashboardDensityScope.of(context);
    final desktop = density.isDesktop;
    final scale = DashboardDensityScope.scaleOf(context);
    final traffics = ref.watch(trafficsProvider);
    final total = ref.watch(totalTrafficProvider);
    final latest = traffics.list.safeLast(const Traffic());
    final samples = traffics.list
        .skip(math.max(0, traffics.length - _seconds))
        .toList();
    final peaks = {
      for (final direction in TrafficDirection.values)
        direction: samples.fold<num>(
          0,
          (peak, value) => math.max(peak, direction.of(value)),
        ),
    };
    final ceiling = math.max(
      _minSpeedScale,
      peaks.values.reduce(math.max) * 1.08,
    );
    final dark = context.colorScheme.brightness == Brightness.dark;
    final colors = {
      TrafficDirection.download: dark
          ? const Color(0xFF35D5FF)
          : const Color(0xFF008FE6),
      TrafficDirection.upload: dark
          ? const Color(0xFFBB9AFF)
          : const Color(0xFF8254E8),
    };
    final l10n = context.appLocalizations;
    final hairline = AetherGlassPalette.of(context).hairline;
    final chart = RepaintBoundary(
      child: Stack(
        fit: StackFit.expand,
        children: [
          for (final y in const [-1.0, 0.0, 1.0])
            Align(
              alignment: Alignment(0, y),
              child: Container(height: 1, color: hairline),
            ),
          for (final direction in colors.keys)
            TrafficSeries(
              key: ValueKey(direction),
              values: [
                for (final sample in samples) direction.of(sample).toDouble(),
              ],
              capacity: _seconds,
              ceiling: ceiling,
              color: colors[direction]!,
            ),
        ],
      ),
    );
    final next = _seconds == trafficSampleLength ? 30 : trafficSampleLength;
    return DashboardCard(
      semanticLabel: l10n.networkSpeed,
      padding: desktop
          ? const EdgeInsets.fromLTRB(20, 14, 20, 16)
          : const EdgeInsets.fromLTRB(17, 12, 17, 14),
      child: Column(
        mainAxisSize: desktop ? MainAxisSize.max : MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          DashboardCardHeader(
            glyph: AppGlyphs.speed,
            title: l10n.networkSpeed,
            trailing: [
              Tooltip(
                message: l10n.secondsCount(next),
                child: PressSurface(
                  fill: AetherGlassPalette.of(context).insetFill,
                  shape: AppShape.all(10),
                  onPressed: () => setState(() => _seconds = next),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 4,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      spacing: 5,
                      children: [
                        GlyphIcon(
                          AppGlyphs.clock,
                          size: 13,
                          color: context.colorScheme.onSurfaceVariant,
                        ),
                        Text(
                          l10n.secondsCount(_seconds),
                          style: DashboardText.label(context),
                        ),
                        GlyphIcon(
                          AppGlyphs.swap,
                          size: 13,
                          color: context.colorScheme.onSurfaceVariant,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 9),
          Row(
            spacing: 12,
            children: [
              for (final direction in colors.keys)
                Expanded(
                  child: _SpeedTile(
                    direction: direction,
                    color: colors[direction]!,
                    speed: direction.of(latest),
                    total: direction.of(total),
                    peak: peaks[direction]!,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 10),
          if (desktop)
            Expanded(child: chart)
          else
            SizedBox(height: 46 * scale, child: chart),
        ],
      ),
    );
  }
}

/// Plot just the samples we have. Padding a newly started session with
/// zeroes would imply the network had been idle during that time.
class TrafficSeries extends StatelessWidget {
  const TrafficSeries({
    super.key,
    required this.values,
    required this.capacity,
    required this.ceiling,
    required this.color,
  }) : assert(capacity > 1),
       assert(ceiling > 0);

  final List<double> values;
  final int capacity;
  final double ceiling;
  final Color color;

  @override
  Widget build(BuildContext context) =>
      CustomPaint(painter: _TrafficPainter(this));
}

class _TrafficPainter extends CustomPainter {
  const _TrafficPainter(this.series);
  final TrafficSeries series;

  @override
  void paint(Canvas canvas, Size size) {
    final values = series.values;
    if (values.isEmpty || size.shortestSide <= 8) return;
    final bounds = (Offset.zero & size).deflate(3);
    final step = bounds.width / (series.capacity - 1);
    Offset point(int i) => Offset(
      bounds.right - (values.length - 1 - i) * step,
      bounds.bottom -
          bounds.height * (values[i] / series.ceiling).clamp(0.0, 1.0),
    );
    final first = point(0);
    final path = Path()..moveTo(first.dx, first.dy);
    var last = first;
    for (var i = 1; i < values.length; i++) {
      final next = point(i);
      // The segment passes through both measured values without overshoot.
      path.cubicTo(
        last.dx + step * .4,
        last.dy,
        next.dx - step * .4,
        next.dy,
        next.dx,
        next.dy,
      );
      last = next;
    }
    final area = Path.from(path)
      ..lineTo(last.dx, bounds.bottom)
      ..lineTo(first.dx, bounds.bottom)
      ..close();
    final fill = LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [
        series.color.withValues(alpha: .28),
        series.color.withValues(alpha: .035),
      ],
    );
    final ink = Paint()..color = series.color;
    canvas
      ..drawPath(area, Paint()..shader = fill.createShader(bounds))
      ..drawPath(
        path,
        ink
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.9,
      )
      ..drawCircle(last, 3, ink..style = PaintingStyle.fill);
  }

  @override
  bool shouldRepaint(_TrafficPainter oldDelegate) =>
      oldDelegate.series.values != series.values ||
      oldDelegate.series.ceiling != series.ceiling ||
      oldDelegate.series.capacity != series.capacity ||
      oldDelegate.series.color != series.color;
}

class _SpeedTile extends StatelessWidget {
  const _SpeedTile({
    required this.direction,
    required this.color,
    required this.speed,
    required this.total,
    required this.peak,
  });

  final TrafficDirection direction;
  final Color color;
  final num speed;
  final num total;
  final num peak;

  @override
  Widget build(BuildContext context) {
    final show = speed.traffic;
    final l10n = context.appLocalizations;
    final density = DashboardDensityScope.of(context);
    return Tooltip(
      message: l10n.trafficPeak('${dashboardTraffic(peak)}/s'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Row(
              spacing: 7,
              children: [
                DecoratedBox(
                  decoration: ShapeDecoration(
                    color: color.withValues(alpha: .13),
                    shape: AppShape.circle,
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(4),
                    child: GlyphIcon(direction.glyph, size: 16, color: color),
                  ),
                ),
                _Figure(
                  show: show,
                  unit: _speedUnit(show),
                  style: density.isDesktop
                      ? AppTextStyle.title1
                      : AppTextStyle.title2,
                  unitStyle: AppTextStyle.caption1,
                ),
              ],
            ),
          ),
          const SizedBox(height: 2),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Row(
              spacing: 7,
              children: [
                Text(
                  direction.labelOf(context),
                  style: DashboardText.label(context),
                ),
                Text(
                  l10n.trafficTotal(dashboardTraffic(total)),
                  style: DashboardText.label(context),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
