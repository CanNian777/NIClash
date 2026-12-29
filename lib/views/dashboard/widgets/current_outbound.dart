import 'dart:math' as math;

import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/common/service_probe.dart';
import 'package:fl_clash/enum/enum.dart';
import 'package:fl_clash/features/features.dart';
import 'package:fl_clash/features/ip_quality/labels.dart';
import 'package:fl_clash/models/models.dart';
import 'package:fl_clash/providers/ip_quality.dart';
import 'package:fl_clash/providers/outbound_ip.dart';
import 'package:fl_clash/providers/providers.dart';
import 'package:fl_clash/providers/routed_probe.dart';
import 'package:fl_clash/ui/icons/icons.dart';
import 'package:fl_clash/views/dashboard/layout.dart';
import 'package:fl_clash/views/dashboard/style.dart';
import 'package:fl_clash/widgets/widgets.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:prism_ui/prism_ui.dart';
import 'package:prism_ui/shapes/shapes.dart';

import 'card.dart';
import 'nian_sky.dart';
import 'proxy_groups.dart';

const _builtinOutbounds = {'DIRECT', 'REJECT', 'REJECT-DROP', 'PASS'};

bool isBuiltinOutbound(String name) => _builtinOutbounds.contains(name);

const _ipMask = '*****';

/// The address the proxied traffic leaves by, next to the start button.
class CurrentOutboundCard extends ConsumerStatefulWidget {
  const CurrentOutboundCard({
    super.key,
    this.panoramic = false,
    this.showGroup = true,
    this.modeBar,
  });

  /// A wide window already lists the group, node and delay in its own panel.
  final bool showGroup;
  final Widget? modeBar;

  /// Wide Windows panels can fit the controls over the illustration.
  final bool panoramic;

  @override
  ConsumerState<CurrentOutboundCard> createState() =>
      _CurrentOutboundCardState();
}

class _CurrentOutboundCardState extends ConsumerState<CurrentOutboundCard> {
  late final OutboundIpProbe _probe;

  @override
  void initState() {
    super.initState();
    _probe = ref.read(outboundIpProbeProvider.notifier)..watch(routedOutbound);
  }

  @override
  void dispose() {
    _probe.unwatch(routedOutbound);
    super.dispose();
  }

  void _refresh(String? ip) {
    _probe.refresh(const [routedOutbound]);
    if (ip != null && ref.read(ipQualityProvider(ip)).hasError) {
      ref.invalidate(ipQualityProvider(ip));
    }
  }

  @override
  Widget build(BuildContext context) {
    final density = DashboardDensityScope.of(context);
    final hasProfile = ref.watch(
      profilesProvider.select((state) => state.isNotEmpty),
    );
    final isStart = ref.watch(isStartProvider);
    final suspended = isStart && ref.watch(suspendProvider);
    final rootAccess =
        rsFeature && (ref.watch(rootAccessProvider).value ?? false);
    final entry = ref.watch(
      outboundIpProbeProvider.select((state) => state.entryOf(routedOutbound)),
    );
    final ipInfo = entry.value;
    final phase = entry.phase;
    final failed = phase == ProbePhase.failed && ipInfo == null;
    final qualityState = ipInfo == null
        ? null
        : ref.watch(ipQualityProvider(ipInfo.ip));
    final quality = qualityState?.value;
    final qualityLoading =
        qualityState != null && quality == null && qualityState.isLoading;
    final loading = ipInfo == null ? !failed : qualityLoading;
    final active = isStart && !suspended;
    final coreStatus = active ? ref.watch(coreStatusProvider) : null;
    final connected =
        coreStatus == CoreStatus.connected &&
        ref.watch(
          routeTrackerProvider.select((route) => route.live && route.proxied),
        );
    final metrics = _OutboundMetrics.of(density);
    final panoramic = widget.panoramic && density.isDesktop;
    final group = widget.showGroup && (panoramic || !density.isDesktop)
        ? dashboardGroup(ref)
        : null;
    final visible = ref.watch(appVisibleProvider);
    final appLocalizations = context.appLocalizations;
    final chipLabel = suspended
        ? appLocalizations.suspended
        : coreStatus == CoreStatus.disconnected
        ? appLocalizations.disconnected
        : isStart
        ? appLocalizations.connecting
        : appLocalizations.notRunning;
    return TweenAnimationBuilder<double>(
      tween: Tween(end: rootAccess ? 1 : 0),
      duration: context.motionDuration(commonDuration),
      builder: (context, root, child) => DashboardCard(
        padding: EdgeInsets.zero,
        active: active,
        elevated: active,
        clipBehavior: Clip.antiAlias,
        semanticLabel: rootAccess
            ? '${appLocalizations.status} ${appLocalizations.root}'
            : appLocalizations.status,
        side: root == 0
            ? BorderSide.none
            : BorderSide(
                color: context.colorScheme.primary.withValues(alpha: root),
                width: 1.5,
              ),
        child: child!,
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final scale = DashboardDensityScope.scaleOf(context);
          final desktop = density.isDesktop;
          final exit = _ExitRow(
            info: ipInfo,
            failed: failed,
            loading: loading,
            checking: phase == ProbePhase.probing || qualityLoading,
            onRefresh: () => _refresh(ipInfo?.ip),
            quality: quality,
            active: active,
            metrics: metrics,
            large: !desktop,
          );
          final footer = Padding(
            padding: EdgeInsets.symmetric(
              horizontal: desktop ? 16 : 18,
              vertical: density.isCompact || !desktop ? 8 : 12,
            ),
            child: !desktop && group != null
                ? Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      SizedBox(
                        height: 34 * scale,
                        child: DashboardGroupLink(group: group),
                      ),
                      _ExitAddress(
                        info: ipInfo,
                        failed: failed,
                        checking: phase == ProbePhase.probing || qualityLoading,
                        onRefresh: () => _refresh(ipInfo?.ip),
                      ),
                    ],
                  )
                : ConstrainedBox(
                    constraints: BoxConstraints(
                      minHeight: desktop ? 0 : 66 * scale,
                    ),
                    child: Row(
                      spacing: 10,
                      children: [
                        Expanded(child: exit),
                        if (constraints.maxWidth / scale >= 344)
                          SizedBox(
                            width: constraints.maxWidth * .26,
                            child: _Organization(
                              quality: quality,
                              loading: loading,
                            ),
                          ),
                      ],
                    ),
                  ),
          );
          final sky = NianSky(
            active: connected && visible,
            wide: desktop,
            builder: (motion) {
              final status = Column(
                mainAxisSize: MainAxisSize.min,
                spacing: 6,
                children: [
                  if (desktop && !panoramic)
                    Text(
                      appLocalizations.status,
                      style: DashboardText.label(context),
                    ),
                  if (connected || (!isStart && (panoramic || !desktop)))
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      spacing: 6,
                      children: [
                        GlyphIcon(
                          connected ? AppGlyphs.checkCircle : AppGlyphs.wifiOff,
                          size: desktop && !panoramic ? 18 : 22,
                          color: connected
                              ? context.colorScheme.primary
                              : context.colorScheme.onSurfaceVariant,
                        ),
                        Text(
                          connected
                              ? appLocalizations.connected
                              : appLocalizations.disconnected,
                          style:
                              (desktop && !panoramic
                                      ? AppTextStyle.title3
                                      : AppTextStyle.title1)
                                  .of(context, emphasized: true),
                        ),
                      ],
                    )
                  else
                    DashboardChip(
                      label: chipLabel,
                      large: !desktop || panoramic,
                    ),
                  if (active && coreStatus != CoreStatus.disconnected)
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      spacing: 5,
                      children: [
                        GlyphIcon(
                          AppGlyphs.clock,
                          size: 14,
                          color: context.colorScheme.onSurfaceVariant,
                        ),
                        const _RunTimeValue(),
                      ],
                    ),
                ],
              );
              final power = RepaintBoundary(
                child: CustomPaint(
                  painter: connected
                      ? NianPowerGlow(motion, context.colorScheme.primary)
                      : null,
                  child: _StartToggle(
                    size: panoramic ? 68 : metrics.buttonSize,
                    enabled: hasProfile,
                    running: isStart,
                    connected: connected,
                    suspended: suspended,
                  ),
                ),
              );
              if (panoramic) {
                return Align(
                  alignment: Alignment.centerLeft,
                  child: SizedBox(
                    width: constraints.maxWidth * .51,
                    child: Padding(
                      padding: const EdgeInsets.only(left: 24, right: 6),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        spacing: 10,
                        children: [
                          Row(
                            spacing: 16,
                            children: [
                              power,
                              Flexible(
                                child: FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: status,
                                ),
                              ),
                            ],
                          ),
                          if (group != null)
                            SizedBox(
                              height: 38 * scale,
                              child: DashboardGroupLink(group: group),
                            )
                          else if (ipInfo != null)
                            _IpChips(
                              quality: quality,
                              loading: loading,
                              large: false,
                            ),
                          _ExitAddress(
                            info: ipInfo,
                            failed: failed,
                            checking:
                                phase == ProbePhase.probing || qualityLoading,
                            onRefresh: () => _refresh(ipInfo?.ip),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }
              return Align(
                alignment: Alignment.centerLeft,
                child: SizedBox(
                  width: constraints.maxWidth * (desktop ? .54 : .42),
                  child: Padding(
                    padding: EdgeInsets.only(left: desktop ? 12 : 4, right: 6),
                    child: desktop
                        ? Row(
                            spacing: 12,
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              power,
                              Flexible(
                                child: FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: status,
                                ),
                              ),
                            ],
                          )
                        : Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            spacing: 18,
                            children: [
                              FittedBox(fit: BoxFit.scaleDown, child: status),
                              power,
                            ],
                          ),
                  ),
                ),
              );
            },
          );
          if (panoramic) return sky;
          return Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (desktop)
                Expanded(child: sky)
              else
                SizedBox(
                  height: (constraints.maxWidth * .65).clamp(195.0, 310.0),
                  child: sky,
                ),
              footer,
              ?widget.modeBar,
            ],
          );
        },
      ),
    );
  }
}

class _ExitAddress extends ConsumerWidget {
  const _ExitAddress({
    required this.info,
    required this.failed,
    required this.checking,
    required this.onRefresh,
  });
  final IpInfo? info;
  final bool failed;
  final bool checking;
  final VoidCallback onRefresh;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ip = info?.ip;
    final l10n = context.appLocalizations;
    final style = AppTextStyle.footnote.of(context, emphasized: true).toTabular;
    final hidden = ref.watch(
      appSettingProvider.select((state) => state.hideIp),
    );
    return Row(
      spacing: 6,
      children: [
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 82),
          child: Text(
            l10n.outboundIp,
            style: DashboardText.label(context),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        Expanded(
          child: ip != null
              ? Tooltip(
                  message: l10n.details(l10n.outboundIp),
                  child: PressSurface(
                    fill: Colors.transparent,
                    shape: AppShape.xs,
                    onPressed: () => showIpQualitySheet(context, ip: ip),
                    child: SizedBox(
                      height: 32 * DashboardDensityScope.scaleOf(context),
                      child: Align(
                        alignment: AlignmentDirectional.centerStart,
                        child: _IpText(ip: ip, style: style),
                      ),
                    ),
                  ),
                )
              : failed
              ? Text(
                  l10n.serviceFailed,
                  style: style,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                )
              : SkeletonText(width: 110, style: style),
        ),
        if (checking)
          const SizedBox.square(
            dimension: 32,
            child: Center(child: ActivityIndicator(size: 16)),
          )
        else
          DashboardIconButton(
            glyph: AppGlyphs.sync,
            tooltip: l10n.retry,
            onPressed: onRefresh,
          ),
        if (ip != null)
          DashboardIconButton(
            glyph: hidden ? AppGlyphs.eyeOff : AppGlyphs.eye,
            tooltip: hidden ? l10n.show : l10n.hideIp,
            onPressed: () => ref
                .read(appSettingProvider.notifier)
                .update((state) => state.copyWith(hideIp: !state.hideIp)),
          ),
      ],
    );
  }
}

class _OutboundMetrics {
  const _OutboundMetrics(this.badgeSize, this.ip, this.buttonSize);
  factory _OutboundMetrics.of(DashboardDensity density) => switch (density) {
    DashboardDensity.standard => const _OutboundMetrics(
      40,
      AppTextStyle.headline,
      68,
    ),
    DashboardDensity.compact => const _OutboundMetrics(
      36,
      AppTextStyle.headline,
      58,
    ),
    DashboardDensity.mobile => const _OutboundMetrics(
      42,
      AppTextStyle.headline,
      82,
    ),
  };

  final double badgeSize;
  final AppTextStyle ip;
  final double buttonSize;
}

class _ExitRow extends StatelessWidget {
  const _ExitRow({
    required this.info,
    required this.failed,
    required this.loading,
    required this.checking,
    required this.onRefresh,
    required this.quality,
    required this.active,
    required this.metrics,
    required this.large,
  });

  final IpInfo? info;
  final bool failed;
  final bool loading;
  final bool checking;
  final VoidCallback onRefresh;
  final IpQuality? quality;
  final bool active;
  final _OutboundMetrics metrics;
  final bool large;

  @override
  Widget build(BuildContext context) {
    final colorScheme = context.colorScheme;
    final style = DashboardText.figure(
      context,
      metrics.ip,
      color: active ? colorScheme.onSurface : colorScheme.onSurfaceVariant,
    ).copyWith(letterSpacing: 0);
    final info = this.info;
    final appLocalizations = context.appLocalizations;
    final Widget ip = info != null
        ? Tooltip(
            message: appLocalizations.details(appLocalizations.outboundIp),
            child: FocusRing(
              shape: AppShape.xs,
              standsOff: true,
              child: PressRegion(
                onTap: () => showIpQualitySheet(context, ip: info.ip),
                shape: AppShape.xs,
                overlay: PressRegion.focusOverlay,
                child: _IpText(ip: info.ip, style: style),
              ),
            ),
          )
        : failed
        ? Text(
            appLocalizations.serviceFailed,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: style.copyWith(color: colorScheme.error),
          )
        : SkeletonText(width: 140, style: style);
    return Row(
      spacing: 12,
      children: [
        _CountryBadge(
          countryCode: info?.countryCode,
          size: metrics.badgeSize,
          active: active,
          checking: checking,
          onRefresh: onRefresh,
        ),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                height:
                    metrics.ip.leading * DashboardDensityScope.scaleOf(context),
                child: Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: ip,
                ),
              ),
              const SizedBox(height: 4),
              if (failed)
                SizedBox(
                  height: _chipHeight(large),
                  child: Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: Text(
                      appLocalizations.tapIconToRetry,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: DashboardText.label(context),
                    ),
                  ),
                )
              else
                _IpChips(quality: quality, loading: loading, large: large),
            ],
          ),
        ),
      ],
    );
  }
}

class _IpText extends ConsumerWidget {
  const _IpText({required this.ip, required this.style});

  final String ip;
  final TextStyle style;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final hideIp = ref.watch(
      appSettingProvider.select((state) => state.hideIp),
    );
    return DashboardFitText(hideIp ? _ipMask : ip, style: style);
  }
}

double _chipHeight(bool large) => large ? 28 : 24;

const _chipSkeletonWidths = [48.0, 72.0];

class _IpChips extends StatelessWidget {
  const _IpChips({
    required this.quality,
    required this.loading,
    required this.large,
  });

  final IpQuality? quality;
  final bool loading;
  final bool large;

  @override
  Widget build(BuildContext context) {
    final quality = this.quality;
    final height = _chipHeight(large);
    // Chips that do not fit wrap onto a clipped second line; the details
    // sheet still lists them all.
    return SizedBox(
      height: height,
      child: ClipRect(
        child: Wrap(
          spacing: 6,
          runSpacing: height,
          children: switch (quality) {
            final quality? => [
              DashboardChip(label: quality.type.label(context), large: large),
              DashboardChip(
                label:
                    '${context.appLocalizations.ipQualityShort} ${quality.level.label(context)}',
                tone: switch (quality.level) {
                  IpQualityLevel.good => DashboardChipTone.ok,
                  IpQualityLevel.normal => DashboardChipTone.idle,
                  IpQualityLevel.risky => DashboardChipTone.warn,
                },
                large: large,
              ),
            ],
            null when loading => [
              for (final width in _chipSkeletonWidths)
                SkeletonPill(width: width, height: height),
            ],
            null => [
              DashboardChip(
                label: context.appLocalizations.ipTypeUnknown,
                large: large,
              ),
            ],
          },
        ),
      ),
    );
  }
}

const _spinPeriod = Duration(milliseconds: 1500);

/// Converts a two-letter ISO 3166-1 alpha-2 country code (e.g. `GB`, `US`) into
/// its corresponding flag emoji (`🇬🇧`, `🇺🇸`), or returns null if invalid.
String? countryCodeToFlag(String? countryCode) {
  if (countryCode == null) return null;
  final normalized = countryCode.trim().toUpperCase();
  if (normalized.length != 2) return null;
  final first = normalized.codeUnitAt(0);
  final second = normalized.codeUnitAt(1);
  const upperA = 0x41;
  const upperZ = 0x5A;
  if (first < upperA || first > upperZ || second < upperA || second > upperZ) {
    return null;
  }
  const offset = 0x1F1E6 - upperA;
  return String.fromCharCodes([offset + first, offset + second]);
}

/// The exit's country flag on a clover that checks the exit again when tapped
/// and turns while it is being checked.
class _CountryBadge extends StatefulWidget {
  const _CountryBadge({
    required this.countryCode,
    required this.size,
    required this.active,
    required this.checking,
    required this.onRefresh,
  });

  final String? countryCode;
  final double size;
  final bool active;
  final bool checking;
  final VoidCallback onRefresh;

  @override
  State<_CountryBadge> createState() => _CountryBadgeState();
}

class _CountryBadgeState extends State<_CountryBadge>
    with SingleTickerProviderStateMixin {
  late final AnimationController _turns = AnimationController(
    vsync: this,
    duration: _spinPeriod,
  );
  var _hovered = false;
  var _focused = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _spin();
  }

  @override
  void didUpdateWidget(_CountryBadge oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.checking != widget.checking) {
      _spin();
    }
  }

  @override
  void dispose() {
    _turns.dispose();
    super.dispose();
  }

  void _spin() {
    if (context.disableAnimations) {
      _turns.value = 0;
    } else if (widget.checking) {
      _turns.repeat();
    } else {
      // A clover looks the same every quarter turn, so it stops on the next.
      final rest = (_turns.value * 4).ceil() / 4;
      _turns.animateTo(rest, duration: _spinPeriod * (rest - _turns.value));
    }
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = context.colorScheme;
    final foreground = widget.active
        ? colorScheme.onSurface
        : colorScheme.onSurfaceVariant;
    final enabled = !widget.checking;
    final size = widget.size;
    final code = widget.countryCode;
    final tooltip = context.appLocalizations.retry;
    final color = Color.alphaBlend(
      foreground.withValues(alpha: enabled && _hovered ? 0.08 : 0),
      DashboardColors.of(context).tone2,
    );
    return Tooltip(
      message: tooltip,
      child: Semantics(
        button: true,
        enabled: enabled,
        label: tooltip,
        child: PressRegion(
          onTap: enabled ? widget.onRefresh : null,
          onHover: (value) => setState(() => _hovered = value),
          onFocusChange: (value) => setState(() => _focused = value),
          child: ElasticPress(
            enabled: enabled,
            child: AnimatedBuilder(
              animation: _turns,
              builder: (_, child) => ShapeBadge(
                shape: MaterialShapes.clover4Leaf,
                color: color,
                size: size,
                rotation: _turns.value * 2 * math.pi,
                ring: _focused ? focusRingSide(colorScheme) : null,
                child: child,
              ),
              child: switch (code?.trim()) {
                null || '' => GlyphIcon(
                  AppGlyphs.proxies,
                  size: size * 0.42,
                  color: foreground,
                ),
                final trimmed => switch (countryCodeToFlag(trimmed)) {
                  final flag? => EmojiText(
                    flag,
                    maxLines: 1,
                    style: AppTextStyle.custom(
                      context,
                      size: size * 0.5,
                      leading: size * 0.5,
                    ),
                  ),
                  null => Text(
                    trimmed.toUpperCase(),
                    maxLines: 1,
                    style: AppTextStyle.footnote
                        .of(context, emphasized: true)
                        .copyWith(
                          color: foreground,
                          letterSpacing: 0.04 * AppTextStyle.footnote.size,
                        ),
                  ),
                },
              },
            ),
          ),
        ),
      ),
    );
  }
}

class _Organization extends StatelessWidget {
  const _Organization({required this.quality, required this.loading});
  final IpQuality? quality;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    final organization = switch (quality) {
      IpQuality(organization: final name?) when name.isNotEmpty => name,
      IpQuality(asn: final asn?) => 'AS$asn',
      _ => null,
    };
    return _Cell(
      label: context.appLocalizations.ipOrganization,
      value: organization != null
          ? _CellText(organization)
          : loading
          ? SkeletonText(width: 96, style: _cellStyle(context))
          : const _Placeholder(),
    );
  }
}

class _Cell extends StatelessWidget {
  const _Cell({required this.label, required this.value});

  final String label;
  final Widget value;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: DashboardText.label(context),
        ),
        const SizedBox(height: 2),
        value,
      ],
    );
  }
}

TextStyle _cellStyle(BuildContext context) =>
    AppTextStyle.subheadline.of(context, emphasized: true).toTabular;

class _CellText extends StatelessWidget {
  const _CellText(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: _cellStyle(context),
    );
  }
}

class _Placeholder extends StatelessWidget {
  const _Placeholder();

  @override
  Widget build(BuildContext context) {
    return Text('—', maxLines: 1, style: _cellStyle(context));
  }
}

class _RunTimeValue extends ConsumerWidget {
  const _RunTimeValue();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return _CellText(getTimeText(ref.watch(runTimeProvider)));
  }
}

class _StartToggle extends ConsumerStatefulWidget {
  const _StartToggle({
    required this.size,
    required this.enabled,
    required this.running,
    required this.connected,
    required this.suspended,
  });

  final double size;
  final bool enabled;
  final bool running;
  final bool connected;
  final bool suspended;

  @override
  ConsumerState<_StartToggle> createState() => _StartToggleState();
}

class _StartToggleState extends ConsumerState<_StartToggle> {
  var _hovered = false;
  var _pressed = false;
  var _focused = false;

  @override
  Widget build(BuildContext context) {
    final scheme = context.colorScheme;
    final l10n = context.appLocalizations;
    final enabled = widget.enabled;
    final live = widget.connected;
    final action = widget.running ? l10n.stop : l10n.start;
    final tooltip = widget.suspended ? l10n.suspended : action;
    // Keep the mode selector's accent. Only a confirmed route gets a solid
    // fill, while the icon and verb identify the action in every state.
    final (fill, ink) = switch ((enabled, live, widget.running)) {
      (false, _, _) => (
        scheme.surfaceContainerHighest,
        scheme.onSurfaceVariant,
      ),
      (true, true, _) => (scheme.primary, scheme.onPrimary),
      (true, false, true) => (
        scheme.primaryContainer,
        scheme.onPrimaryContainer,
      ),
      _ => (scheme.surface, scheme.onPrimaryContainer),
    };
    final shade = Color.alphaBlend(
      ink.withValues(alpha: _hovered || _focused ? .12 : 0),
      fill,
    );
    final glass = LiquidGlassScope.of(context);
    final center = SizedBox.square(
      dimension: widget.size,
      child: ExcludeSemantics(
        child: Padding(
          padding: EdgeInsets.all(widget.size * .13),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                GlyphIcon(
                  widget.suspended
                      ? AppGlyphs.wifiOff
                      : AppGlyphs.playPause(widget.running ? 1 : 0),
                  key: ValueKey(
                    widget.suspended
                        ? 'suspended'
                        : widget.running
                        ? 'stop'
                        : 'start',
                  ),
                  fill: widget.suspended ? 0 : 1,
                  color: ink,
                  size: widget.size * .42,
                ),
                Text(
                  action,
                  maxLines: 1,
                  style: AppTextStyle.footnote
                      .of(context, emphasized: true)
                      .copyWith(color: ink),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    return Tooltip(
      message: tooltip,
      child: Semantics(
        button: true,
        enabled: enabled,
        toggled: widget.running,
        label: action,
        child: PressRegion(
          onTap: enabled
              ? () => ref.read(commonActionProvider.notifier).toggleRunning()
              : null,
          onHover: (value) => setState(() => _hovered = value),
          onPressedChanged: (value) => setState(() => _pressed = value),
          onFocusChange: (value) => setState(() => _focused = value),
          child: ElasticPress(
            enabled: enabled,
            child: AnimatedContainer(
              duration: context.motionDuration(
                const Duration(milliseconds: 180),
              ),
              decoration: ShapeDecoration(
                shape: AppShape.circle.copyWith(
                  side: _focused
                      ? focusRingSide(scheme, standsOff: true)
                      : enabled && !live
                      ? BorderSide(
                          color: scheme.primary.withValues(alpha: .68),
                          width: 1.5,
                        )
                      : BorderSide.none,
                ),
                color: shade,
                shadows: [
                  BoxShadow(
                    color: scheme.primary.withValues(alpha: live ? .32 : .09),
                    blurRadius: 16,
                    offset: const Offset(0, 5),
                  ),
                ],
              ),
              child: glass
                  ? LiquidGlass(
                      style: LiquidGlassStyle.tinted(scheme, shade),
                      clipper: const ShapeBorderClipper(shape: AppShape.circle),
                      pressed: _pressed,
                      child: center,
                    )
                  : center,
            ),
          ),
        ),
      ),
    );
  }
}
