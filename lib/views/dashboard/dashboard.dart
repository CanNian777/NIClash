import 'dart:math' as math;

import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/enum/enum.dart';
import 'package:fl_clash/providers/providers.dart';
import 'package:fl_clash/ui/icons/icons.dart';
import 'package:fl_clash/widgets/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';

import 'edit.dart';
import 'layout.dart';
import 'widget_registry.dart';
import 'widgets/widgets.dart';

const _servicePairColumnMin = 290.0;

const _desktopMaxCanvasWidth = 1520.0;
const _desktopSplitMinWidth = 860.0;
const _telemetryThreeColMinWidth = 668.0;

class DashboardView extends ConsumerStatefulWidget {
  const DashboardView({super.key, this.platform});

  /// The host's platform when null.
  final SupportPlatform? platform;

  @override
  ConsumerState<DashboardView> createState() => _DashboardViewState();
}

class _DashboardViewState extends ConsumerState<DashboardView> {
  var _editing = false;
  final _cardKeys = <DashboardWidget, GlobalKey>{};
  late final ScrollController _controller;

  @override
  void initState() {
    super.initState();
    _controller = sheetScrollController(context);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _setEditing(bool editing) {
    setState(() => _editing = editing);
  }

  GlobalKey _cardKeyOf(DashboardWidget widget) =>
      _cardKeys.putIfAbsent(widget, GlobalKey.new);

  @override
  Widget build(BuildContext context) {
    final platform = widget.platform ?? SupportPlatform.currentPlatform;
    final viewSize = ref.watch(viewSizeProvider);
    final sideWidth = ref.watch(sideWidthProvider);
    final scale = math.max(1.0, MediaQuery.textScalerOf(context).scale(1));
    final size = Size(viewSize.width - sideWidth, viewSize.height) / scale;
    final editable = !DashboardDensity.of(size).isDesktop;
    if (!editable) {
      _editing = false;
    }
    final editing = _editing;
    final gap = cardSpacingOf(context, ref.watch(viewModeProvider));
    final appLocalizations = context.appLocalizations;
    final windows = !editable && platform == SupportPlatform.Windows;
    final canSearch =
        windows &&
        ref.watch(
          visibleGroupsStateProvider.select(
            (groups) => groups.value.isNotEmpty,
          ),
        );
    void search() => showProxiesSheet(context, search: true);
    return Scaffold(
      onQuickSearch: canSearch ? search : null,
      backgroundColor: Colors.transparent,
      title: editing
          ? appLocalizations.editDashboard
          : windows
          ? appLocalizations.dashboard
          : appName,
      titleWidget: !editing && editable && platform == SupportPlatform.Android
          ? Row(
              mainAxisSize: MainAxisSize.min,
              spacing: 8,
              children: [
                Image.asset(
                  'assets/images/icon.png',
                  width: 28,
                  height: 28,
                  cacheWidth: 96,
                  excludeFromSemantics: true,
                ),
                const Flexible(
                  child: Text(
                    appName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            )
          : null,
      actions: [
        if (canSearch) _SearchProxies(onPressed: search),
        if (windows ||
            (!editing &&
                platform == SupportPlatform.Android &&
                size.width >= 360))
          const _SkyThemeButton(),
        if (!editing) const LiveStatusButton(),
        if (editable && !editing)
          AppBarActionButton(
            data: IconButtonData(
              glyph: AppGlyphs.edit,
              tooltip: appLocalizations.editDashboard,
              onPressed: () => _setEditing(true),
            ),
          ),
      ],
      confirmationAction: editing
          ? IconButtonData(
              glyph: AppGlyphs.check,
              tooltip: appLocalizations.done,
              onPressed: () => _setEditing(false),
            )
          : null,
      // The providers learn a resize a frame late, too late for the cards.
      body: LayoutBuilder(
        builder: (context, constraints) {
          final room = constraints.biggest / scale;
          final layout = DashboardDensity.of(room);
          return DashboardDensityScope(
            density: layout,
            scale: scale,
            child: layout.isDesktop
                ? _DesktopDashboard(
                    platform: platform,
                    columns: dashboardColumnsOf(room.width),
                    gap: gap,
                  )
                : _MobileDashboard(
                    controller: _controller,
                    platform: platform,
                    gap: gap,
                    editing: editing,
                    cardKeyOf: _cardKeyOf,
                    onDone: () => _setEditing(false),
                  ),
          );
        },
      ),
    );
  }
}

class _SearchProxies extends StatelessWidget {
  const _SearchProxies({required this.onPressed});
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final l10n = context.appLocalizations;
    final scheme = context.colorScheme;
    return Tooltip(
      message: '${l10n.search} · ${l10n.proxies} (Ctrl+K)',
      child: PressSurface(
        fill: AetherGlassPalette.of(context).cardGradientTop,
        shape: AppShape.all(14),
        onPressed: onPressed,
        child: SizedBox(
          width: 216,
          height: 38,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Row(
              spacing: 8,
              children: [
                GlyphIcon(
                  AppGlyphs.search,
                  size: 17,
                  color: scheme.onSurfaceVariant,
                ),
                Expanded(
                  child: Text(
                    '${l10n.search} · ${l10n.proxies}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyle.footnote
                        .of(context)
                        .copyWith(color: scheme.onSurfaceVariant),
                  ),
                ),
                Text(
                  'Ctrl K',
                  style: AppTextStyle.caption1
                      .of(context)
                      .copyWith(color: scheme.onSurfaceVariant),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SkyThemeButton extends ConsumerWidget {
  const _SkyThemeButton();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.appLocalizations;
    final current = ref.watch(
      themeSettingProvider.select((props) => props.themeMode),
    );
    return AppBarActionButton(
      data: IconButtonData(
        glyph: AppGlyphs.sun,
        tooltip: l10n.themeMode,
        onPressed: null,
        menuItems: () => [
          for (final (value, text) in [
            (ThemeMode.system, l10n.auto),
            (ThemeMode.light, l10n.light),
            (ThemeMode.dark, l10n.dark),
          ])
            PopupMenuItem(
              label: text,
              checked: current == value,
              onPressed: () {
                if (!context.mounted) return;
                ref
                    .read(themeSettingProvider.notifier)
                    .update((state) => state.copyWith(themeMode: value));
              },
            ),
        ],
      ),
    );
  }
}

/// Narrow windows stack the control rows. Wider Windows layouts reserve the
/// full width below the two overview rows for the live connection feed.
class _DesktopDashboard extends StatelessWidget {
  const _DesktopDashboard({
    required this.platform,
    required this.columns,
    required this.gap,
  });

  final SupportPlatform platform;
  final int columns;
  final double gap;

  @override
  Widget build(BuildContext context) {
    final density = DashboardDensityScope.of(context);
    final compact = density.isCompact;
    final scale = DashboardDensityScope.scaleOf(context);
    final base = EdgeInsetsDirectional.fromSTEB(
      18,
      context.contentTopPadding,
      24,
      24 + MediaQuery.paddingOf(context).bottom,
    );

    final heroHeight = (compact ? 176 : 208) * scale;
    final modeHeight = (compact ? 54 : 60) * scale;
    final hasTakeover = DashboardWidget.networkTakeover.platforms.contains(
      platform,
    );
    final takeoverHeight = hasTakeover
        ? (compact ? 56 : 62) * scale
        : modeHeight;
    final cardRowHeight = (compact ? 152 : 176) * scale;
    final summaryHeight = (compact ? 112 : 120) * scale;
    final tablesMinHeight = connectionsTableMinHeight(density, scale);

    return LayoutBuilder(
      builder: (context, constraints) {
        final rawWidth = math.max(0.0, constraints.maxWidth - base.horizontal);
        final canvasWidth = math.min(rawWidth, _desktopMaxCanvasWidth * scale);
        final extraInset = (rawWidth - canvasWidth) / 2;
        final padding = base.copyWith(
          start: base.start + extraInset,
          end: base.end + extraInset,
        );

        if (platform == SupportPlatform.Windows &&
            canvasWidth >= _desktopSplitMinWidth * scale) {
          return _WindowsDashboard(
            padding: padding.copyWith(
              bottom: 8 + MediaQuery.paddingOf(context).bottom,
            ),
            gap: gap.clamp(12.0, 16.0),
          );
        }

        Widget sized(double height, Widget child) =>
            SizedBox(height: height, child: child);

        Widget rowOf(List<Widget> children) => Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: gap,
          children: [
            for (final child in children)
              Expanded(child: RepaintBoundary(child: child)),
          ],
        );

        final takeoverWidget = hasTakeover
            ? rowOf(const [
                NetworkTakeoverTile(TakeoverSwitch.systemProxy),
                NetworkTakeoverTile(TakeoverSwitch.tun),
              ])
            : const RepaintBoundary(child: VpnTile());

        // Medium desktop windows: clean centered 2-column Liquid Glass Bento.
        if (columns == 2 || canvasWidth < _desktopSplitMinWidth * scale) {
          return SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: padding,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: gap,
              children: [
                sized(
                  heroHeight,
                  const _OnScreen(
                    child: RepaintBoundary(child: CurrentOutboundCard()),
                  ),
                ),
                sized(
                  modeHeight,
                  const RepaintBoundary(child: OutboundModeBar()),
                ),
                sized(takeoverHeight, takeoverWidget),
                sized(
                  cardRowHeight,
                  rowOf(const [
                    SpeedCard(direction: TrafficDirection.download),
                    SpeedCard(direction: TrafficDirection.upload),
                  ]),
                ),
                sized(
                  cardRowHeight,
                  rowOf(const [ProfilesCard(), ServiceStatusCard()]),
                ),
                sized(
                  cardRowHeight,
                  rowOf(const [IntranetIpCard(), MemoryInfo()]),
                ),
                sized(
                  summaryHeight,
                  rowOf(const [
                    ConnectionStatsCard(),
                    ProxyGroupsSummaryCard(),
                  ]),
                ),
              ],
            ),
          );
        }

        // Wide desktop windows: Asymmetric Stage (Command Left / Telemetry Right).
        final stageGap = math.max(gap, 16.0);
        final leftWidth = (canvasWidth * 0.36).clamp(
          352.0 * scale,
          444.0 * scale,
        );
        final rightWidth = math.max(0.0, canvasWidth - leftWidth - stageGap);
        final threeTelemetryCols =
            rightWidth >= _telemetryThreeColMinWidth * scale;
        final serviceCardWidth = threeTelemetryCols
            ? math.max(0.0, (rightWidth - gap * 2) / 3)
            : math.max(0.0, (rightWidth - gap) / 2);
        final serviceColumns = serviceCardWidth >= _servicePairColumnMin * scale
            ? 2
            : 1;

        final leftTopHeight =
            heroHeight + modeHeight + takeoverHeight + gap * 3;
        final rightRowHeight = threeTelemetryCols
            ? cardRowHeight
            : (compact ? 152 : 164) * scale;
        final rightTopRows = threeTelemetryCols ? 2 : 3;
        final rightTopHeight =
            rightRowHeight * rightTopRows + gap * rightTopRows;
        final viewportContentHeight = math.max(
          0.0,
          constraints.maxHeight - padding.vertical,
        );
        final minBottomHeight = math.max(
          viewportContentHeight - math.max(leftTopHeight, rightTopHeight),
          0.0,
        );
        final showLiveTables = minBottomHeight >= tablesMinHeight;
        final stageHeight = showLiveTables
            ? viewportContentHeight
            : math.max(
                viewportContentHeight,
                math.max(leftTopHeight, rightTopHeight) + summaryHeight,
              );
        final leftBottomHeight = math.max(
          summaryHeight,
          stageHeight - leftTopHeight,
        );
        final rightBottomHeight = math.max(
          summaryHeight,
          stageHeight - rightTopHeight,
        );

        final rightTopWidgets = threeTelemetryCols
            ? [
                sized(
                  rightRowHeight,
                  rowOf([
                    const SpeedCard(direction: TrafficDirection.download),
                    const SpeedCard(direction: TrafficDirection.upload),
                    ServiceStatusCard(columns: serviceColumns),
                  ]),
                ),
                sized(
                  rightRowHeight,
                  rowOf(const [ProfilesCard(), IntranetIpCard(), MemoryInfo()]),
                ),
              ]
            : [
                sized(
                  rightRowHeight,
                  rowOf(const [
                    SpeedCard(direction: TrafficDirection.download),
                    SpeedCard(direction: TrafficDirection.upload),
                  ]),
                ),
                sized(
                  rightRowHeight,
                  rowOf([
                    const ProfilesCard(),
                    ServiceStatusCard(columns: serviceColumns),
                  ]),
                ),
                sized(
                  rightRowHeight,
                  rowOf(const [IntranetIpCard(), MemoryInfo()]),
                ),
              ];

        return SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: padding,
          child: SizedBox(
            height: stageHeight,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: stageGap,
              children: [
                SizedBox(
                  width: leftWidth,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: gap,
                    children: [
                      sized(
                        heroHeight,
                        const _OnScreen(
                          child: RepaintBoundary(child: CurrentOutboundCard()),
                        ),
                      ),
                      sized(
                        modeHeight,
                        const RepaintBoundary(child: OutboundModeBar()),
                      ),
                      sized(takeoverHeight, takeoverWidget),
                      if (showLiveTables)
                        const Expanded(
                          child: RepaintBoundary(child: ProxyGroupsCard()),
                        )
                      else
                        sized(
                          leftBottomHeight,
                          const RepaintBoundary(
                            child: ProxyGroupsSummaryCard(),
                          ),
                        ),
                    ],
                  ),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: gap,
                    children: [
                      ...rightTopWidgets,
                      if (showLiveTables)
                        const Expanded(
                          child: RepaintBoundary(child: ConnectionsTableCard()),
                        )
                      else
                        sized(
                          rightBottomHeight,
                          const RepaintBoundary(child: ConnectionStatsCard()),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// The overview has two rows with a shared column boundary. The feed gets
/// the remaining height and falls back to counters on a short window.
class _WindowsDashboard extends StatelessWidget {
  const _WindowsDashboard({required this.padding, required this.gap});

  final EdgeInsetsDirectional padding;
  final double gap;

  @override
  Widget build(BuildContext context) {
    final density = DashboardDensityScope.of(context);
    final scale = DashboardDensityScope.scaleOf(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth - padding.horizontal;
        final statusHeight = 40 * scale;
        final room =
            constraints.maxHeight - padding.vertical - statusHeight - gap * 2;
        final minTable = connectionsTableMinHeight(density, scale);
        final live = room >= 362 * scale + minTable;
        final minFeed = live ? minTable : 112 * scale;
        final rows = (room - minFeed).clamp(362 * scale, 480 * scale);
        final top = (rows * .52).clamp(192 * scale, 248 * scale);
        final middle = rows - top;
        final feed = math.max(minFeed, room - rows);
        final controls = (width * .36).clamp(306 * scale, 478 * scale);

        Widget pair(double height, Widget left, Widget right) {
          return SizedBox(
            height: height,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: gap,
              children: [
                Expanded(child: RepaintBoundary(child: left)),
                SizedBox(
                  width: controls,
                  child: RepaintBoundary(child: right),
                ),
              ],
            ),
          );
        }

        return SingleChildScrollView(
          padding: padding,
          physics: const AlwaysScrollableScrollPhysics(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              pair(
                top,
                _OnScreen(
                  child: CurrentOutboundCard(panoramic: true, showGroup: !live),
                ),
                const NetworkControlCard(),
              ),
              SizedBox(height: gap),
              pair(
                middle,
                const NetworkSpeedCard(),
                live
                    ? const ProxyGroupsCard(dense: true)
                    : const ProxyGroupsSummaryCard(),
              ),
              SizedBox(height: gap),
              SizedBox(
                height: feed,
                child: RepaintBoundary(
                  child: live
                      ? const ConnectionsTableCard()
                      : const ConnectionStatsCard(),
                ),
              ),
              SizedBox(
                height: statusHeight,
                child: const Row(
                  spacing: 8,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(flex: 2, child: ProfilesCard(inline: true)),
                    Flexible(child: ServiceStatusCard(inline: true)),
                    Flexible(child: MemoryInfo(inline: true)),
                    Flexible(child: IntranetIpCard(inline: true)),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _MobileDashboard extends ConsumerWidget {
  const _MobileDashboard({
    required this.controller,
    required this.platform,
    required this.gap,
    required this.editing,
    required this.cardKeyOf,
    required this.onDone,
  });

  final ScrollController controller;
  final SupportPlatform platform;
  final double gap;
  final bool editing;
  final GlobalKey Function(DashboardWidget widget) cardKeyOf;
  final VoidCallback onDone;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final saved = ref.watch(
      dashboardStateProvider.select((state) => state.dashboardWidgets),
    );
    final top = context.contentTopPadding;
    final bottom = 16 + context.bottomInset;
    return CustomScrollView(
      controller: controller,
      // A viewport per card lays them all out and holds the scroll end still.
      scrollCacheExtent: editing
          ? ScrollCacheExtent.viewport(DashboardWidget.values.length.toDouble())
          : null,
      slivers: [
        SliverLayoutBuilder(
          builder: (context, constraints) {
            final side = dashboardMobileSideOf(constraints.crossAxisExtent);
            final widgets = [
              for (final widget in saved)
                if (widget.platforms.contains(platform)) widget,
            ];
            if (editing) {
              return DashboardEditor(
                platform: platform,
                widgets: widgets,
                cardKeyOf: cardKeyOf,
                padding: EdgeInsets.fromLTRB(side, top, side, bottom),
                gap: gap,
                onDone: onDone,
              );
            }
            // Join only adjacent cards. The editor always sees the actual
            // saved list, including a moved or removed mode picker.
            final joinAt = widgets.indexOf(DashboardWidget.currentOutbound);
            final joinMode =
                platform == SupportPlatform.Android &&
                joinAt >= 0 &&
                joinAt + 1 < widgets.length &&
                widgets[joinAt + 1] == DashboardWidget.outboundMode;
            return SliverPadding(
              padding: EdgeInsets.fromLTRB(side, top, side, bottom),
              // A lazy list estimates the cards it has not laid out from the
              // ones it has; cards this uneven move the scroll end as it goes.
              sliver: SliverToBoxAdapter(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: gap,
                  children: [
                    for (final (index, widget) in widgets.indexed)
                      if (!joinMode || index != joinAt + 1)
                        _OnScreen(
                          child: RepaintBoundary(
                            key: cardKeyOf(widget),
                            child: joinMode && index == joinAt
                                ? const CurrentOutboundCard(
                                    modeBar: OutboundModeCard(embedded: true),
                                  )
                                : widget.card,
                          ),
                        ),
                  ],
                ),
              ),
            );
          },
        ),
      ],
    );
  }
}

/// Stops a card's tickers, polls and provider updates out of view, where an
/// update still costs Impeller a frame of the whole screen.
class _OnScreen extends StatefulWidget {
  const _OnScreen({required this.child});

  final Widget child;

  @override
  State<_OnScreen> createState() => _OnScreenState();
}

class _OnScreenState extends State<_OnScreen> {
  ScrollPosition? _position;
  var _shown = true;
  var _checkPending = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final position = Scrollable.maybeOf(context)?.position;
    if (position != _position) {
      _position?.removeListener(_checkAfterLayout);
      _position = position?..addListener(_checkAfterLayout);
    }
  }

  @override
  void dispose() {
    _position?.removeListener(_checkAfterLayout);
    super.dispose();
  }

  // Only layout places the card, and a card above can move it unscrolled.
  void _checkAfterLayout() {
    if (_checkPending) {
      return;
    }
    _checkPending = true;
    SchedulerBinding.instance.addPostFrameCallback((_) {
      _checkPending = false;
      _check();
    });
  }

  void _check() {
    final box = mounted ? context.findRenderObject() : null;
    if (box is! RenderBox || !box.hasSize || !box.attached) {
      return;
    }
    final RenderObject? viewport = RenderAbstractViewport.maybeOf(box);
    if (viewport is! RenderBox) {
      return;
    }
    final rect = MatrixUtils.transformRect(
      box.getTransformTo(viewport),
      Offset.zero & box.size,
    );
    final shown = rect.overlaps(Offset.zero & viewport.size);
    if (shown != _shown) {
      setState(() => _shown = shown);
    }
  }

  @override
  Widget build(BuildContext context) {
    _checkAfterLayout();
    return TickerMode(enabled: _shown, child: widget.child);
  }
}
