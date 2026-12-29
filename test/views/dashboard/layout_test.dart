import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/enum/enum.dart';
import 'package:fl_clash/models/models.dart';
import 'package:fl_clash/providers/providers.dart';
import 'package:fl_clash/state.dart';
import 'package:fl_clash/views/dashboard/dashboard.dart';
import 'package:fl_clash/views/dashboard/layout.dart';
import 'package:fl_clash/views/dashboard/widgets/widgets.dart';
import 'package:fl_clash/views/proxies/proxies.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:prism_ui/prism_ui.dart' show ThemeMode;

import '../../helpers/test_app.dart';
import '../../helpers/test_profiles.dart';

void main() {
  test('the window picks the density', () {
    DashboardDensity of(double width, double height) =>
        DashboardDensity.of(Size(width, height));

    expect(of(1220, 900), DashboardDensity.standard);
    expect(of(1220, 824), DashboardDensity.standard);
    expect(of(1220, 823), DashboardDensity.compact);
    expect(of(1220, 500), DashboardDensity.compact);
    expect(of(1039, 900), DashboardDensity.compact);
    expect(of(860, 900), DashboardDensity.compact);
    expect(of(859, 900), DashboardDensity.standard);
    expect(of(640, 900), DashboardDensity.standard);
    expect(of(640, 823), DashboardDensity.compact);
    expect(of(639, 900), DashboardDensity.mobile);
    expect(dashboardColumnsOf(860), 4);
    expect(dashboardColumnsOf(859), 2);
  });

  late ProviderContainer container;

  setUp(() {
    container = ProviderContainer(
      overrides: [profilesProvider.overrideWith(TestProfiles.new)],
    );
    globalState.container = container;
    container.listen(groupsProvider, (_, _) {});
  });

  void seedGroups(int count) {
    container.read(groupsProvider.notifier).value = [
      for (var index = 0; index < count; index++)
        Group(
          type: GroupType.Selector,
          name: 'G$index',
          hidden: false,
          all: [Proxy(name: 'N$index', type: 'ss')],
        ),
    ];
  }

  tearDown(() => container.dispose());

  Future<void> pumpDashboard(
    WidgetTester tester,
    Size size, {
    SupportPlatform platform = SupportPlatform.Windows,
    double textScale = 1,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = textScale;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    container.read(viewSizeProvider.notifier).value = size;
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: TestApp(child: DashboardView(platform: platform)),
      ),
    );
    await tester.pump();
  }

  Future<void> teardown(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(seconds: 5));
  }

  Rect rectOf(WidgetTester tester, Type type) =>
      tester.getRect(find.byType(type).first);

  double scrollExtentOf(WidgetTester tester) => tester
      .state<ScrollableState>(find.byType(Scrollable).first)
      .position
      .maxScrollExtent;

  testWidgets('Windows pairs the sky and traffic with controls and groups '
      'above a full width feed', (tester) async {
    await pumpDashboard(tester, const Size(1220, 824));

    final hero = rectOf(tester, CurrentOutboundCard);
    final control = rectOf(tester, NetworkControlCard);
    final speed = rectOf(tester, NetworkSpeedCard);
    final groups = rectOf(tester, ProxyGroupsCard);
    final table = rectOf(tester, ConnectionsTableCard);
    final profile = rectOf(tester, ProfilesCard);

    expect(hero.left, speed.left);
    expect(hero.right, speed.right);
    expect(hero.right, lessThan(control.left));
    expect(control.left, groups.left);
    expect(control.top, hero.top);
    expect(groups.top, speed.top);
    expect(groups.top, greaterThan(control.bottom));
    expect(table.top, greaterThan(speed.bottom));
    expect(table.left, hero.left);
    expect(table.right, groups.right);
    expect(profile.top, greaterThanOrEqualTo(table.bottom));
    expect(
      rectOf(tester, MemoryInfo).center.dy,
      closeTo(profile.center.dy, .01),
    );
    expect(
      rectOf(tester, ServiceStatusCard).center.dy,
      closeTo(profile.center.dy, .01),
    );
    expect(
      rectOf(tester, IntranetIpCard).center.dy,
      closeTo(profile.center.dy, .01),
    );
    expect(find.byType(OutboundModeBar), findsOneWidget);
    expect(scrollExtentOf(tester), 0);
    expect(tester.takeException(), isNull);
    await teardown(tester);
  });

  testWidgets(
    'the Windows controls toggle independently and LAN details open from the footer',
    (tester) async {
      container.listen(localIpProvider, (_, _) {});
      container.read(localIpProvider.notifier).value = '192.168.100.200';
      await pumpDashboard(tester, const Size(1220, 824));
      final proxy = container.read(networkSettingProvider).systemProxy;
      final tun = container.read(patchClashConfigProvider).tun.enable;
      await tester.tap(find.text('System proxy'));
      await tester.pump();
      expect(container.read(networkSettingProvider).systemProxy, !proxy);
      expect(container.read(patchClashConfigProvider).tun.enable, tun);
      await tester.tap(find.text('TUN'));
      await tester.pump();
      expect(container.read(patchClashConfigProvider).tun.enable, !tun);
      expect(container.read(networkSettingProvider).systemProxy, !proxy);
      expect(find.text('192.168.100.200', findRichText: true), findsOneWidget);
      container
          .read(appSettingProvider.notifier)
          .update((state) => state.copyWith(hideIp: true));
      await tester.pump();
      expect(find.text('192.168.100.200', findRichText: true), findsNothing);
      await tester.tap(find.byTooltip('Intranet IP'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.byType(IntranetIpCard), findsNWidgets(2));
      expect(tester.takeException(), isNull);
      await teardown(tester);
    },
  );

  testWidgets(
    'Ctrl+K opens focused proxy search and restores the previous query',
    (tester) async {
      seedGroups(2);
      final query = queryProvider(QueryTag.proxies);
      container.listen(query, (_, _) {});
      container.read(query.notifier).value = 'original';
      await pumpDashboard(tester, const Size(1220, 824));
      await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
      await tester.sendKeyEvent(LogicalKeyboardKey.keyK);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pump(const Duration(milliseconds: 500));

      final search = find.descendant(
        of: find.byType(ProxiesView),
        matching: find.byType(EditableText),
      );
      expect(search, findsOneWidget);
      expect(tester.widget<EditableText>(search).focusNode.hasFocus, isTrue);
      expect(container.read(query), isEmpty);
      await tester.enterText(search, 'N1');
      await tester.pump();
      expect(container.read(query), 'N1');
      Navigator.of(tester.element(find.byType(ProxiesView))).pop();
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(container.read(query), 'original');
      await teardown(tester);
    },
  );

  testWidgets('the Android theme shortcut offers light, dark and automatic', (
    tester,
  ) async {
    await pumpDashboard(
      tester,
      const Size(412, 915),
      platform: SupportPlatform.Android,
    );
    for (final (label, mode) in [
      ('Dark', ThemeMode.dark),
      ('Light', ThemeMode.light),
      ('Auto', ThemeMode.system),
    ]) {
      await tester.tap(find.byTooltip('Theme mode'));
      for (var i = 0; i < 12; i++) {
        await tester.pump(const Duration(milliseconds: 60));
      }
      await tester.tap(find.text(label).last);
      for (var i = 0; i < 12; i++) {
        await tester.pump(const Duration(milliseconds: 60));
      }
      expect(container.read(themeSettingProvider).themeMode, mode);
    }
    await teardown(tester);
  });

  testWidgets(
    'the active group fits resized Windows and Android dashboards with large text',
    (tester) async {
      seedGroups(10);
      for (final (size, scale, platform) in const [
        (Size(902, 680), 1.0, SupportPlatform.Windows),
        (Size(1320, 1160), 1.4, SupportPlatform.Windows),
        (Size(1920, 1440), 2.0, SupportPlatform.Windows),
        (Size(320, 680), 1.0, SupportPlatform.Android),
        (Size(360, 720), 1.5, SupportPlatform.Android),
        (Size(412, 915), 2.0, SupportPlatform.Android),
      ]) {
        await pumpDashboard(tester, size, platform: platform, textScale: scale);
        final showsGroupList =
            find.byType(ProxyGroupsCard).evaluate().isNotEmpty &&
            platform == SupportPlatform.Windows;
        expect(
          find.byType(DashboardGroupLink),
          showsGroupList ? findsNothing : findsOneWidget,
        );
        expect(
          tester.takeException(),
          isNull,
          reason: '$platform $size at $scale',
        );
      }
      await teardown(tester);
    },
  );

  testWidgets(
    'wide macOS desktop splits into left command stage and right telemetry '
    'workspace with live tables',
    (tester) async {
      await pumpDashboard(
        tester,
        const Size(1220, 824),
        platform: SupportPlatform.MacOS,
      );

      final current = rectOf(tester, CurrentOutboundCard);
      final mode = rectOf(tester, OutboundModeBar);
      final systemProxy = tester.getRect(
        find.byType(NetworkTakeoverTile).first,
      );
      final tun = tester.getRect(find.byType(NetworkTakeoverTile).last);
      final groups = rectOf(tester, ProxyGroupsCard);

      final speed = rectOf(tester, SpeedCard);
      final service = rectOf(tester, ServiceStatusCard);
      final profile = rectOf(tester, ProfilesCard);
      final intranet = rectOf(tester, IntranetIpCard);
      final memory = rectOf(tester, MemoryInfo);
      final table = rectOf(tester, ConnectionsTableCard);

      // Left Command Stage: stacked cleanly and pinned to the left edge.
      expect(current.height, 208);
      expect(mode.top, current.bottom + 16);
      expect(mode.height, 60);
      expect(mode.width, closeTo(current.width, 0.01));
      expect(systemProxy.top, mode.bottom + 16);
      expect(tun.top, systemProxy.top);
      expect(tun.right, closeTo(current.right, 0.01));
      expect(groups.top, systemProxy.bottom + 16);
      expect(groups.left, closeTo(current.left, 0.01));
      expect(groups.bottom, closeTo(824 - 24, 0.01));

      // Right Telemetry Workspace sits beside the command stage.
      expect(speed.left, greaterThan(current.right));
      expect(speed.top, current.top);
      expect(service.top, speed.top);
      expect(profile.top, speed.bottom + 16);
      expect(intranet.top, profile.top);
      expect(memory.top, profile.top);
      expect(table.top, profile.bottom + 16);
      expect(table.left, closeTo(speed.left, 0.01));
      expect(table.bottom, closeTo(824 - 24, 0.01));
      expect(scrollExtentOf(tester), 0);
      expect(find.byType(OutboundModeCard), findsNothing);
      expect(tester.takeException(), isNull);

      await teardown(tester);
    },
  );

  testWidgets('a wide macOS window elevates service status to two columns '
      'and caps centered canvas width', (tester) async {
    await pumpDashboard(
      tester,
      const Size(2560, 1440),
      platform: SupportPlatform.MacOS,
    );

    final current = rectOf(tester, CurrentOutboundCard);
    final memory = rectOf(tester, MemoryInfo);
    expect(
      tester.widget<ServiceStatusCard>(find.byType(ServiceStatusCard)).columns,
      2,
    );
    expect(memory.right - current.left, closeTo(1520, 0.5));
    expect(current.left - 18, closeTo(2560 - 24 - memory.right, 0.5));
    expect(
      rectOf(tester, ConnectionsTableCard).bottom,
      closeTo(1440 - 24, 0.5),
    );
    expect(rectOf(tester, ProxyGroupsCard).bottom, closeTo(1440 - 24, 0.5));
    expect(tester.takeException(), isNull);

    await teardown(tester);
  });

  testWidgets('the default Windows window fits the live feed '
      'beside the expanded sidebar and a title bar', (tester) async {
    const sidebar = 238.0;
    const titleBar = 32.0;
    await pumpDashboard(
      tester,
      Size(
        defaultWindowSize.width - sidebar,
        defaultWindowSize.height - titleBar,
      ),
    );

    expect(find.byType(ConnectionsTableCard), findsOneWidget);
    expect(find.byType(ProxyGroupsCard), findsOneWidget);
    expect(tester.takeException(), isNull);

    await teardown(tester);
  });

  testWidgets('a short window switches smoothly to compact density without '
      'scrolling when tables still fit', (tester) async {
    await pumpDashboard(tester, const Size(1220, 720));

    final height = rectOf(tester, CurrentOutboundCard).height;
    expect(height, inInclusiveRange(192, 248));
    expect(rectOf(tester, NetworkControlCard).height, height);
    expect(rectOf(tester, OutboundModeBar).height, 46);
    expect(rectOf(tester, IntranetIpCard).height, lessThanOrEqualTo(40));
    expect(find.byType(ConnectionsTableCard), findsOneWidget);
    expect(find.byType(ProxyGroupsCard), findsOneWidget);
    expect(scrollExtentOf(tester), 0);
    expect(tester.takeException(), isNull);

    await teardown(tester);
  });

  testWidgets('a window too short for live tables replaces both with summary '
      'cards so no nested scrollables exist', (tester) async {
    seedGroups(12);
    await pumpDashboard(tester, const Size(1000, 620));

    expect(find.byType(ConnectionsTableCard), findsNothing);
    expect(find.byType(ProxyGroupsCard), findsNothing);
    expect(find.byType(ConnectionStatsCard), findsOneWidget);
    expect(find.byType(ProxyGroupsSummaryCard), findsOneWidget);
    expect(find.text('12 groups', findRichText: true), findsOneWidget);
    expect(find.byType(Scrollable), findsOneWidget);
    expect(tester.takeException(), isNull);

    await pumpDashboard(tester, const Size(1000, 500));
    expect(scrollExtentOf(tester), greaterThan(0));
    expect(find.byType(Scrollable), findsOneWidget);
    expect(tester.takeException(), isNull);

    await teardown(tester);
  });

  testWidgets('a resize lays the cards out for the new width in its first '
      'frame, before the view size catches up', (tester) async {
    await pumpDashboard(tester, const Size(1440, 900));

    tester.view.physicalSize = const Size(600, 800);
    await tester.pump();
    expect(tester.takeException(), isNull);
    expect(find.byType(OutboundModeCard), findsOneWidget);
    expect(find.byType(OutboundModeBar), findsNothing);

    tester.view.physicalSize = const Size(800, 900);
    await tester.pump();
    expect(tester.takeException(), isNull);
    expect(rectOf(tester, OutboundModeBar).width, 800 - 18 - 24);

    tester.view.physicalSize = const Size(1440, 900);
    await tester.pump();
    expect(tester.takeException(), isNull);
    expect(find.byType(ConnectionsTableCard), findsOneWidget);

    await teardown(tester);
  });

  testWidgets('larger text grows the box of every line without clipping', (
    tester,
  ) async {
    container.listen(localIpProvider, (_, _) {});
    container.read(localIpProvider.notifier).value = '192.168.100.200';
    List<String> clipped() => [
      for (final paragraph in tester.renderObjectList<RenderParagraph>(
        find.byType(RichText),
      ))
        if (paragraph.getMaxIntrinsicHeight(paragraph.size.width) >
            paragraph.size.height + 0.5)
          paragraph.text.toPlainText(),
    ];
    for (final (size, platform) in const [
      (Size(1440, 900), SupportPlatform.Windows),
      (Size(1000, 1000), SupportPlatform.Windows),
      (Size(412, 915), SupportPlatform.Android),
    ]) {
      for (final textScale in const [1.2, 1.4]) {
        await pumpDashboard(
          tester,
          size,
          platform: platform,
          textScale: textScale,
        );
        expect(clipped(), isEmpty, reason: '$size x$textScale');
        expect(tester.takeException(), isNull);
      }
    }

    await teardown(tester);
  });

  testWidgets('a mid-width window uses a clean two-column Liquid Glass Bento '
      'flow', (tester) async {
    await pumpDashboard(tester, const Size(800, 900));
    final gap = cardSpacingOf(
      tester.element(find.byType(CurrentOutboundCard)),
      ViewMode.laptop,
    );

    final current = rectOf(tester, CurrentOutboundCard);
    final mode = rectOf(tester, OutboundModeBar);
    final tun = tester.getRect(find.byType(NetworkTakeoverTile).last);
    final speed = rectOf(tester, SpeedCard);
    final profile = rectOf(tester, ProfilesCard);
    final service = rectOf(tester, ServiceStatusCard);

    expect(current.width, 800 - 18 - 24);
    expect(mode.width, current.width);
    expect(speed.width, closeTo((current.width - gap) / 2, 0.01));
    expect(tun.width, closeTo(speed.width, 0.01));
    expect(speed.top, tun.bottom + gap);
    expect(profile.top, speed.bottom + gap);
    expect(service.top, profile.top);
    expect(service.left, closeTo(profile.right + gap, 0.01));
    expect(find.byType(OutboundModeCard), findsNothing);
    expect(tester.takeException(), isNull);

    await tester.scrollUntilVisible(
      find.byType(ProxyGroupsSummaryCard),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    final stats = rectOf(tester, ConnectionStatsCard);
    final groups = rectOf(tester, ProxyGroupsSummaryCard);
    expect(stats.width, closeTo(speed.width, 0.01));
    expect(groups.top, stats.top);
    expect(groups.left, closeTo(stats.right + gap, 0.01));
    expect(find.byType(ConnectionsTableCard), findsNothing);
    expect(find.byType(Scrollable), findsOneWidget);
    expect(tester.takeException(), isNull);

    await teardown(tester);
  });

  testWidgets('larger text grows rows proportionally and folds narrow windows '
      'cleanly', (tester) async {
    await pumpDashboard(tester, const Size(1400, 1000), textScale: 1.2);
    expect(
      rectOf(tester, CurrentOutboundCard).height,
      inInclusiveRange(192 * 1.2, 248 * 1.2),
    );
    expect(tester.takeException(), isNull);

    await pumpDashboard(tester, const Size(1000, 1000), textScale: 1.2);
    final current = rectOf(tester, CurrentOutboundCard);
    expect(current.width, 1000 - 18 - 24);
    expect(current.height, closeTo(208 * 1.2, 0.01));
    expect(tester.takeException(), isNull);

    await pumpDashboard(tester, const Size(760, 1000), textScale: 1.2);
    expect(find.byType(ConnectionsTableCard), findsNothing);
    expect(find.byType(OutboundModeBar), findsNothing);
    expect(rectOf(tester, CurrentOutboundCard).width, 560);

    await teardown(tester);
  });

  testWidgets('a narrow desktop window shows the phone cards in a centred '
      'column, takeover in place of the VPN', (tester) async {
    await pumpDashboard(tester, const Size(620, 700));

    final card = rectOf(tester, CurrentOutboundCard);
    expect(card.width, 560);
    expect(card.center.dx, closeTo(310, 0.01));
    expect(find.byType(NetworkTakeoverCard), findsOneWidget);
    expect(find.byType(VpnCard), findsNothing);
    expect(find.byType(OutboundModeCard), findsOneWidget);
    expect(find.byType(OutboundModeBar), findsNothing);

    await teardown(tester);
  });

  testWidgets('a phone shows the saved cards edge to edge', (tester) async {
    await pumpDashboard(
      tester,
      const Size(400, 900),
      platform: SupportPlatform.Android,
    );

    final card = rectOf(tester, CurrentOutboundCard);
    expect(card.left, 16);
    expect(card.right, 400 - 16);
    expect(find.byType(VpnCard), findsOneWidget);
    expect(find.byType(NetworkTakeoverCard), findsNothing);

    await teardown(tester);
  });

  testWidgets('a tablet or a landscape phone gets the desktop workspace with '
      'VPN switch in place of takeover', (tester) async {
    for (final size in const [Size(1280, 800), Size(915, 412)]) {
      await pumpDashboard(tester, size, platform: SupportPlatform.Android);

      final mode = rectOf(tester, OutboundModeBar);
      final vpn = rectOf(tester, VpnTile);
      expect(vpn.width, closeTo(mode.width, 0.01));
      expect(vpn.height, mode.height);
      expect(find.byType(NetworkTakeoverTile), findsNothing);
      expect(find.byType(CurrentOutboundCard), findsOneWidget);
      expect(find.byType(NetworkSpeedCard), findsNothing);
      expect(tester.takeException(), isNull);
    }

    await teardown(tester);
  });
}
