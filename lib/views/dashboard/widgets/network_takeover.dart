import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/providers/providers.dart';
import 'package:fl_clash/ui/icons/icons.dart';
import 'package:fl_clash/ui/ui.dart';
import 'package:fl_clash/views/config/tun_settings_dialog.dart';
import 'package:fl_clash/views/dashboard/layout.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'card.dart';
import 'outbound_mode.dart';

typedef _RowMetrics = ({
  EdgeInsets padding,
  double titleStart,
  double radius,
  double icon,
  bool subtitle,
});

const _RowMetrics _cardRowMetrics = (
  padding: EdgeInsets.fromLTRB(10, 10, 12, 10),
  titleStart: 14,
  radius: 20,
  icon: 38,
  subtitle: true,
);

/// A tile's icon and switch sit as far in from its ends as from its edges, so
/// a full pill keeps both concentric with its corners. Without the icon, the
/// title lines up with the content of the cards above and below.
_RowMetrics _tileMetricsOf(DashboardDensity density) => density.isCompact
    ? (
        padding: const EdgeInsets.fromLTRB(10, 0, 12, 0),
        titleStart: dashboardCardPadding(density).left,
        radius: dashboardCardRadius(density),
        icon: 36,
        subtitle: false,
      )
    : (
        padding: const EdgeInsets.fromLTRB(12, 0, 16, 0),
        titleStart: dashboardCardPadding(density).left,
        radius: dashboardCardRadius(density),
        icon: 40,
        subtitle: true,
      );

enum TakeoverSwitch { systemProxy, tun }

class _TakeoverRow extends ConsumerWidget {
  const _TakeoverRow({
    required this.kind,
    required this.metrics,
    required this.showIcon,
    this.color,
  });

  final TakeoverSwitch kind;
  final _RowMetrics metrics;
  final bool showIcon;
  final Color? color;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final appLocalizations = context.appLocalizations;
    final systemProxy = kind == TakeoverSwitch.systemProxy;
    final title = _titleOf(context, kind);
    final value = systemProxy
        ? ref.watch(networkSettingProvider.select((state) => state.systemProxy))
        : ref.watch(
            patchClashConfigProvider.select((state) => state.tun.enable),
          );
    final on = systemProxy
        ? appLocalizations.portValue(
            ref.watch(
              patchClashConfigProvider.select((state) => state.mixedPort),
            ),
          )
        : appLocalizations.enabled;
    void change(bool value) => systemProxy
        ? ref
              .read(networkSettingProvider.notifier)
              .update((state) => state.copyWith(systemProxy: value))
        : ref
              .read(patchClashConfigProvider.notifier)
              .update((state) => state.copyWith.tun(enable: value));
    final hasSettingsAction = !systemProxy && system.isDesktop;
    final trailingAction = hasSettingsAction
        ? _TunSettingsButton(
            compact: !showIcon,
            tooltip: appLocalizations.tun,
            onPressed: () => showTunSettingsDialog(context),
          )
        : null;
    final effectivePadding = showIcon
        ? metrics.padding
        : hasSettingsAction
        ? metrics.padding.copyWith(left: 12, right: 10)
        : metrics.padding.copyWith(left: metrics.titleStart);
    return DashboardSwitchRow(
      glyph: systemProxy ? AppGlyphs.shuffle : AppGlyphs.vpn,
      title: title,
      subtitle: metrics.subtitle
          ? value
                ? on
                : appLocalizations.disabled
          : null,
      value: value,
      iconSize: metrics.icon,
      padding: effectivePadding,
      radius: metrics.radius,
      color: color,
      showIcon: showIcon,
      trailingAction: trailingAction,
      onTap: () => change(!value),
      onChanged: change,
    );
  }
}

class _TunSettingsButton extends StatelessWidget {
  const _TunSettingsButton({
    required this.compact,
    required this.tooltip,
    required this.onPressed,
  });

  final bool compact;
  final String tooltip;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final size = compact ? 24.0 : 30.0;
    final iconSize = compact ? 15.0 : 17.0;
    return Tooltip(
      message: tooltip,
      child: PressSurface(
        fill: Colors.transparent,
        shape: AppShape.circle,
        onPressed: onPressed,
        child: SizedBox.square(
          dimension: size,
          child: Center(
            child: GlyphIcon(
              AppGlyphs.settings,
              size: iconSize,
              color: context.colorScheme.onSurfaceVariant,
            ),
          ),
        ),
      ),
    );
  }
}

String _titleOf(BuildContext context, TakeoverSwitch kind) => switch (kind) {
  TakeoverSwitch.systemProxy => context.appLocalizations.systemProxy,
  TakeoverSwitch.tun => context.appLocalizations.tun,
};

/// Keeps mode, system proxy and TUN within the same desktop panel.
class NetworkControlCard extends StatelessWidget {
  const NetworkControlCard({super.key});

  @override
  Widget build(BuildContext context) {
    final scale = DashboardDensityScope.scaleOf(context);
    final title = context.appLocalizations.networkTakeover;
    const metrics = (
      padding: EdgeInsets.fromLTRB(0, 0, 4, 0),
      titleStart: 2.0,
      radius: 12.0,
      icon: 32.0,
      subtitle: false,
    );
    return DashboardCard(
      semanticLabel: title,
      padding: const EdgeInsets.fromLTRB(18, 14, 18, 10),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final showIcon = DashboardSwitchRow.iconFits(
            context,
            width: constraints.maxWidth,
            iconSize: metrics.icon,
            padding: metrics.padding,
            extraReservedWidth: 36,
            titles: [
              for (final kind in TakeoverSwitch.values) _titleOf(context, kind),
            ],
          );
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              DashboardCardHeader(glyph: AppGlyphs.shuffle, title: title),
              const SizedBox(height: 8),
              SizedBox(
                height: 46 * scale,
                child: const OutboundModeBar(embedded: true),
              ),
              const SizedBox(height: 6),
              for (final kind in TakeoverSwitch.values) ...[
                if (kind == TakeoverSwitch.tun)
                  Container(
                    height: 1,
                    color: AetherGlassPalette.of(context).hairline,
                  ),
                Expanded(
                  child: _TakeoverRow(
                    kind: kind,
                    metrics: metrics,
                    showIcon: showIcon,
                    color: Colors.transparent,
                  ),
                ),
              ],
            ],
          );
        },
      ),
    );
  }
}

/// Both switches in one card, for the card list of a narrow window.
class NetworkTakeoverCard extends StatelessWidget {
  const NetworkTakeoverCard({super.key});

  @override
  Widget build(BuildContext context) {
    const metrics = _cardRowMetrics;
    final appLocalizations = context.appLocalizations;
    return DashboardCard(
      semanticLabel: appLocalizations.networkTakeover,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          DashboardCardHeader(
            glyph: AppGlyphs.shuffle,
            title: appLocalizations.networkTakeover,
          ),
          const SizedBox(height: 12),
          LayoutBuilder(
            builder: (context, constraints) {
              final showIcon = DashboardSwitchRow.iconFits(
                context,
                width: constraints.maxWidth,
                iconSize: metrics.icon,
                padding: metrics.padding,
                extraReservedWidth: system.isDesktop ? 36 : 0,
                titles: [
                  for (final kind in TakeoverSwitch.values)
                    _titleOf(context, kind),
                ],
              );
              return Column(
                spacing: 8,
                children: [
                  for (final kind in TakeoverSwitch.values)
                    _TakeoverRow(
                      kind: kind,
                      metrics: metrics,
                      showIcon: showIcon,
                    ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

/// One switch as a Liquid Glass Control Center tile on the desktop dashboard.
class NetworkTakeoverTile extends ConsumerWidget {
  const NetworkTakeoverTile(this.kind, {super.key});

  final TakeoverSwitch kind;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final metrics = _tileMetricsOf(DashboardDensityScope.of(context));
    final enabled = kind == TakeoverSwitch.systemProxy
        ? ref.watch(networkSettingProvider.select((state) => state.systemProxy))
        : ref.watch(
            patchClashConfigProvider.select((state) => state.tun.enable),
          );
    return DashboardCard(
      padding: EdgeInsets.zero,
      active: enabled,
      child: LayoutBuilder(
        builder: (context, constraints) => _TakeoverRow(
          kind: kind,
          metrics: metrics,
          color: Colors.transparent,
          showIcon: DashboardSwitchRow.iconFits(
            context,
            width: constraints.maxWidth,
            iconSize: metrics.icon,
            padding: metrics.padding,
            extraReservedWidth: system.isDesktop ? 44 : 0,
            titles: [
              for (final kind in TakeoverSwitch.values) _titleOf(context, kind),
            ],
          ),
        ),
      ),
    );
  }
}

void _setVpn(WidgetRef ref, bool value) => ref
    .read(vpnSettingProvider.notifier)
    .update((state) => state.copyWith(enable: value));

/// The VPN switch in the grid's control row, in place of the takeover tiles.
class VpnTile extends ConsumerWidget {
  const VpnTile({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final appLocalizations = context.appLocalizations;
    final metrics = _tileMetricsOf(DashboardDensityScope.of(context));
    final enabled = ref.watch(
      vpnSettingProvider.select((state) => state.enable),
    );
    return DashboardCard(
      padding: EdgeInsets.zero,
      active: enabled,
      child: DashboardSwitchRow(
        glyph: AppGlyphs.vpn,
        title: 'VPN',
        subtitle: metrics.subtitle
            ? enabled
                  ? appLocalizations.enabled
                  : appLocalizations.disabled
            : null,
        value: enabled,
        iconSize: metrics.icon,
        padding: metrics.padding,
        radius: metrics.radius,
        color: Colors.transparent,
        onTap: () => _setVpn(ref, !enabled),
        onChanged: (value) => _setVpn(ref, value),
      ),
    );
  }
}

class VpnCard extends ConsumerWidget {
  const VpnCard({super.key});

  static const _iconSize = 48.0;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final appLocalizations = context.appLocalizations;
    final colorScheme = context.colorScheme;
    final palette = AetherGlassPalette.of(context);
    final enabled = ref.watch(
      vpnSettingProvider.select((state) => state.enable),
    );
    void change(bool value) => _setVpn(ref, value);
    return DashboardCard(
      semanticLabel: 'VPN',
      padding: dashboardCardPadding(
        DashboardDensityScope.of(context),
      ).copyWith(top: 16, bottom: 16),
      onTap: () => change(!enabled),
      child: Row(
        spacing: 14,
        children: [
          AnimatedSwitcher(
            duration: context.motionDuration(commonDuration),
            child: enabled
                ? AetherIconBadge(
                    key: const ValueKey(true),
                    glyph: AppGlyphs.vpn,
                    colors: (
                      Color.lerp(colorScheme.primary, Colors.white, 0.24)!,
                      colorScheme.primary,
                    ),
                    size: _iconSize,
                    iconSize: 22,
                  )
                : Container(
                    key: const ValueKey(false),
                    width: _iconSize,
                    height: _iconSize,
                    decoration: ShapeDecoration(
                      color: palette.insetFill,
                      shape: AppShape.all(14),
                    ),
                    child: Center(
                      child: GlyphIcon(
                        AppGlyphs.vpn,
                        size: 22,
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'VPN',
                  style: AppTextStyle.callout.of(context, emphasized: true),
                ),
                Text(
                  enabled
                      ? appLocalizations.enabled
                      : appLocalizations.disabled,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyle.footnote
                      .of(context)
                      .copyWith(color: colorScheme.onSurfaceVariant),
                ),
              ],
            ),
          ),
          DashboardSwitch(
            value: enabled,
            semanticLabel: 'VPN',
            onChanged: change,
          ),
        ],
      ),
    );
  }
}
