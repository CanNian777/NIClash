import 'package:fl_clash/enum/enum.dart';
import 'package:fl_clash/models/models.dart';
import 'package:fl_clash/providers/providers.dart';
import 'package:fl_clash/state.dart';
import 'package:fl_clash/ui/aether/desktop_chrome.dart';
import 'package:fl_clash/views/navigation.dart';
import 'package:fl_clash/views/profiles/profiles.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/test_app.dart';
import '../helpers/test_profiles.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late ProviderContainer container;

  setUp(() {
    container = ProviderContainer(
      overrides: [
        profilesProvider.overrideWith(TestProfiles.new),
        navigationItemsStateProvider.overrideWithValue(
          NavigationItemsState(value: navigation.getItems(hasProxies: true)),
        ),
      ],
    );
    globalState.container = container;
  });
  tearDown(() => container.dispose());

  Future<void> show(WidgetTester tester, Size size, Widget page) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = size;
    container.read(viewSizeProvider.notifier).value = size;
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: TestApp(child: page),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets(
    'the empty profile page keeps the add menu reachable at large text',
    (tester) async {
      tester.platformDispatcher.textScaleFactorTestValue = 1.6;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await show(tester, const Size(320, 520), const ProfilesView());
      expect(
        find.image(const AssetImage('assets/images/nian/envelope.webp')),
        findsOneWidget,
      );
      final add = find.text('Add profile');
      await tester.ensureVisible(add);
      await tester.pumpAndSettle();
      await tester.tap(add);
      await tester.pumpAndSettle();
      expect(find.text('Link'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'the sidebar keeps room for destinations before showing the plane',
    (tester) async {
      container
          .read(currentPageLabelProvider.notifier)
          .toPage(PageLabel.proxies);
      const nav = Text('Navigation');
      final flight = find.image(
        const AssetImage('assets/images/nian/flight.webp'),
      );
      for (final (height, progress, visible) in [
        (800.0, 1.0, true),
        (310.0, 1.0, false),
        (800.0, 0.0, false),
      ]) {
        await show(
          tester,
          Size(1280, height),
          NianSidebarPane(progress: progress, itemCount: 5, child: nav),
        );
        expect(flight, visible ? findsOneWidget : findsNothing);
        expect(find.text('Navigation'), findsOneWidget);
      }
      container
          .read(currentPageLabelProvider.notifier)
          .toPage(PageLabel.dashboard);
      await show(
        tester,
        const Size(1280, 800),
        const NianSidebarPane(progress: 1, itemCount: 5, child: nav),
      );
      expect(flight, findsNothing);
    },
  );
}
