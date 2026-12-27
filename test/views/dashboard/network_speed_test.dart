import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/core/controller.dart';
import 'package:fl_clash/core/interface.dart';
import 'package:fl_clash/enum/enum.dart';
import 'package:fl_clash/models/models.dart';
import 'package:fl_clash/providers/providers.dart';
import 'package:fl_clash/state.dart';
import 'package:fl_clash/views/dashboard/widgets/traffic.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../../helpers/host_scaffold.dart';
import '../../helpers/test_app.dart';
import '../../helpers/test_profiles.dart';

class _MockCore extends Mock implements CoreHandlerInterface {}

const _size = Size(400, 800);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late _MockCore core;
  late ProviderContainer container;

  setUp(() {
    core = _MockCore();
    container = ProviderContainer(
      overrides: [
        profilesProvider.overrideWith(TestProfiles.new),
        coreHandlerProvider.overrideWithValue(CoreController.scoped(core)),
        coreStatusProvider.overrideWithBuild((_, _) => CoreStatus.connected),
      ],
    );
    globalState.container = container;
  });

  tearDown(() => container.dispose());

  Future<void> pumpCard(WidgetTester tester, Widget card) async {
    container.read(viewSizeProvider.notifier).value = _size;
    tester.view.physicalSize = _size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: TestApp(
          child: HostScaffold(body: ListView(children: [card])),
        ),
      ),
    );
    await tester.pump();
    await tester.pump();
  }

  Future<void> teardownCard(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(seconds: 2));
  }

  void addTraffic(Traffic traffic) =>
      container.read(trafficsProvider.notifier).addTraffic(traffic);

  Finder tileOf(String label) => find.ancestor(
    of: find.text(label),
    matching: find.byWidgetPredicate(
      (widget) => widget.runtimeType.toString() == '_SpeedTile',
    ),
  );

  testWidgets('reads each direction\'s speed and session total', (
    tester,
  ) async {
    addTraffic(const Traffic(up: 2048, down: 4096));
    addTraffic(const Traffic(up: 1024, down: 3072));
    container.read(totalTrafficProvider.notifier).value = const Traffic(
      up: 5120,
      down: 6144,
    );

    await pumpCard(tester, const NetworkSpeedCard());

    final upload = tileOf('Upload');
    final download = tileOf('Download');
    Finder inTile(Finder tile, String text) =>
        find.descendant(of: tile, matching: find.textContaining(text));
    expect(inTile(upload, '${_traffic(1024)}/s'), findsOneWidget);
    expect(inTile(upload, 'Total ${_traffic(5120)}'), findsOneWidget);
    expect(inTile(download, '${_traffic(3072)}/s'), findsOneWidget);
    expect(inTile(download, 'Total ${_traffic(6144)}'), findsOneWidget);
    expect(find.textContaining(_traffic(4096)), findsNothing);

    await teardownCard(tester);
  });

  testWidgets(
    'both directions share one time axis and scale as the window changes',
    (tester) async {
      addTraffic(const Traffic(up: 1024, down: 1 << 20));
      for (var i = 0; i < 30; i++) {
        addTraffic(const Traffic(up: 4096, down: 20480));
      }
      await pumpCard(tester, const NetworkSpeedCard());
      final charts = find.byType(TrafficSeries);
      expect(charts, findsNWidgets(2));
      expect(tester.getRect(charts.first), tester.getRect(charts.last));
      expect(
        tester.getRect(charts.first).top,
        greaterThan(tester.getRect(tileOf('Download')).bottom),
      );
      final download = tester.widget<TrafficSeries>(charts.first);
      final upload = tester.widget<TrafficSeries>(charts.last);
      expect(download.capacity, 60);
      expect(download.values.first, 1 << 20);
      expect(download.ceiling, upload.ceiling);
      expect(download.ceiling, greaterThanOrEqualTo(1 << 20));
      expect(download.color, isNot(upload.color));

      await tester.tap(find.textContaining('60').first);
      await tester.pump();
      for (final chart in tester.widgetList<TrafficSeries>(charts)) {
        expect(chart.capacity, 30);
        expect(chart.values.length, 30);
        expect(chart.ceiling, lessThan(1 << 20));
      }
      await tester.tap(find.textContaining('30').first);
      await tester.pump();
      expect(tester.widget<TrafficSeries>(charts.first).values.first, 1 << 20);
      await teardownCard(tester);
    },
  );

  testWidgets(
    'a phone keeps both totals clear of the chart at large text sizes',
    (tester) async {
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await pumpCard(tester, const NetworkSpeedCard());
      final chart = tester.getRect(find.byType(TrafficSeries).first);
      expect(find.textContaining('Total'), findsNWidgets(2));
      for (final tile in [tileOf('Upload'), tileOf('Download')]) {
        expect(tester.getRect(tile).bottom, lessThan(chart.top));
      }
      expect(tester.takeException(), isNull);
      await teardownCard(tester);
    },
  );

  testWidgets('a desktop card keeps its peak to the window it charts', (
    tester,
  ) async {
    addTraffic(const Traffic(up: 1 << 20));
    for (var i = 0; i < trafficSampleLength; i++) {
      addTraffic(const Traffic(up: 2048));
    }

    await pumpCard(tester, const SpeedCard(direction: TrafficDirection.upload));

    expect(find.textContaining(_traffic(1 << 20)), findsNothing);
    expect(find.textContaining('${_traffic(2048)}/s'), findsWidgets);

    await teardownCard(tester);
  });
}

String _traffic(num bytes) {
  final show = bytes.traffic;
  return '${show.value} ${show.unit}';
}
