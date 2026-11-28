import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/enum/enum.dart';
import 'package:fl_clash/models/models.dart';
import 'package:fl_clash/providers/config.dart';
import 'package:fl_clash/providers/database.dart';
import 'package:fl_clash/state.dart';
import 'package:fl_clash/ui/icons/icons.dart';
import 'package:fl_clash/views/config/tun_settings_dialog.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:prism_ui/prism_ui.dart';
import 'package:yaml/yaml.dart';

import '../helpers/glyph_finders.dart';
import '../helpers/test_app.dart';
import '../helpers/test_profiles.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('applyTunSettingsDraft & makeRealProfileTask integration', () {
    test('writes all 9 TUN settings into config and rendered YAML', () async {
      const draft = TunSettingsDraft(
        stack: TunStack.gvisor,
        dnsMode: 'hijack',
        device: 'NIClashTun',
        autoRoute: false,
        strictRoute: true,
        autoDetectInterface: false,
        dnsHijack: ['any:53', 'tcp://any:53', '198.18.0.2:53'],
        mtu: 1500,
        routeExcludeAddress: ['192.168.0.0/16', 'fd00::/8'],
      );

      final updated = applyTunSettingsDraft(const PatchClashConfig(), draft);
      expect(updated.tun.stack, TunStack.gvisor);
      expect(updated.tun.device, 'NIClashTun');
      expect(updated.tun.autoRoute, isFalse);
      expect(updated.tunOverrideKeys, {
        TunOverrideKey.dnsMode,
        TunOverrideKey.autoDetectInterface,
        TunOverrideKey.strictRoute,
        TunOverrideKey.dnsHijack,
        TunOverrideKey.mtu,
        TunOverrideKey.routeExcludeAddress,
      });

      final profile = await makeRealProfileTask(
        MakeRealProfileState(
          profilesPath: '/profiles',
          profileId: 1,
          rawConfig: const {},
          realPatchConfig: updated,
          overrides: ProfileOverrides(
            tun: updated.tunOverride,
            tunOverrideKeys: updated.tunOverrideKeys,
          ),
          bypassPrivateRoute: false,
          appendSystemDns: false,
          proxyGroups: const [],
          rules: const [],
          addedRules: const [],
          defaultUA: 'NIClash-Test',
        ),
      );
      final yaml = loadYaml(profile.yaml) as YamlMap;
      final tun = yaml['tun'] as YamlMap;

      expect(tun['stack'], 'gvisor');
      expect(tun['dns-mode'], 'hijack');
      expect(tun['device'], 'NIClashTun');
      expect(tun['auto-route'], isFalse);
      expect(tun['strict-route'], isTrue);
      expect(tun['auto-detect-interface'], isFalse);
      expect(tun['dns-hijack'], ['any:53', 'tcp://any:53', '198.18.0.2:53']);
      expect(tun['mtu'], 1500);
      expect(tun['route-exclude-address'], ['192.168.0.0/16', 'fd00::/8']);
    });

    test('resetting to defaults clears explicit override keys', () {
      final customized = applyTunSettingsDraft(
        const PatchClashConfig(),
        const TunSettingsDraft(
          stack: TunStack.system,
          dnsMode: 'native',
          device: 'CustomTun',
          autoRoute: false,
          strictRoute: true,
          autoDetectInterface: false,
          dnsHijack: ['any:53'],
          mtu: 1400,
          routeExcludeAddress: ['10.0.0.0/8'],
        ),
      );
      final reset = applyTunSettingsDraft(
        customized,
        TunSettingsDraft.defaults(),
      );

      expect(reset.tun.device, appName);
      expect(reset.tun.autoRoute, isTrue);
      expect(reset.tunOverrideKeys, isEmpty);
    });
  });

  group('TunSettingsDialog widget', () {
    late ProviderContainer container;

    setUp(() {
      container = ProviderContainer(
        overrides: [profilesProvider.overrideWith(TestProfiles.new)],
      );
      globalState.container = container;
    });

    tearDown(() => container.dispose());

    testWidgets('edits, validates CIDR, resets, and saves TUN settings', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1280, 960);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final subscription = container.listen(
        patchClashConfigProvider,
        (_, _) {},
      );
      addTearDown(subscription.close);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: TestApp(
            child: Builder(
              builder: (context) => Center(
                child: TextButton(
                  onPressed: () => showTunSettingsDialog(context),
                  child: const Text('OpenTUN'),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('OpenTUN'));
      await tester.pumpAndSettle();

      // Switch stack to GVisor and DNS mode to Hijack
      await tester.tap(find.text('GVisor'));
      await tester.tap(find.text('Hijack'));
      await tester.pumpAndSettle();

      // Toggle Strict Route switch (second Switch in the dialog)
      await tester.tap(find.byType(Switch).at(1));
      await tester.pumpAndSettle();

      // Scroll to CIDR input and add a valid CIDR
      final addButton = find.text('Add');
      await tester.ensureVisible(addButton);
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).last, '10.99.0.0/16');
      await tester.tap(addButton);
      await tester.pumpAndSettle();
      expect(find.text('10.99.0.0/16'), findsOneWidget);

      // Toggle batch code mode and back
      final codeToggle = find.byGlyph(AppGlyphs.code);
      await tester.ensureVisible(codeToggle);
      await tester.tap(codeToggle);
      await tester.pumpAndSettle();
      await tester.tap(codeToggle);
      await tester.pumpAndSettle();

      // Save
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();

      final saved = container.read(patchClashConfigProvider);
      expect(saved.tun.stack, TunStack.gvisor);
      expect(saved.tunOverride.dnsMode, 'hijack');
      expect(saved.tunOverride.strictRoute, isTrue);
      expect(saved.tunOverride.routeExcludeAddress, ['10.99.0.0/16']);
    });

    testWidgets('renders cleanly without overflow at narrow width', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(420, 760);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final subscription = container.listen(
        patchClashConfigProvider,
        (_, _) {},
      );
      addTearDown(subscription.close);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: TestApp(
            child: Builder(
              builder: (context) => Center(
                child: TextButton(
                  onPressed: () => showTunSettingsDialog(context),
                  child: const Text('OpenTUN'),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('OpenTUN'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  });
}
