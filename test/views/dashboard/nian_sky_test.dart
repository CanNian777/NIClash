import 'package:fl_clash/views/dashboard/widgets/nian_sky.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:prism_ui/prism_ui.dart';

import '../../helpers/test_app.dart';

void main() {
  for (final wide in [false, true]) {
    testWidgets('the ${wide ? 'wide' : 'mobile'} scene only moves in view', (
      tester,
    ) async {
      late Animation<double> motion;
      Future<void> show({
        bool active = true,
        bool visible = true,
        bool onPage = true,
        bool reduced = false,
      }) async {
        await tester.pumpWidget(
          TestApp(
            child: MediaQuery(
              data: MediaQueryData(disableAnimations: reduced),
              child: PageActivityScope(
                isActive: onPage,
                child: TickerMode(
                  enabled: visible,
                  child: NianSky(
                    active: active,
                    wide: wide,
                    builder: (animation) {
                      motion = animation;
                      return const SizedBox.expand();
                    },
                  ),
                ),
              ),
            ),
          ),
        );
      }

      Future<void> expectStill() async {
        final held = motion.value;
        await tester.pump(const Duration(milliseconds: 800));
        expect(motion.value, held);
      }

      await show(active: false);
      await expectStill();
      await show();
      await tester.pump(const Duration(milliseconds: 600));
      expect(motion.value, greaterThan(0));
      await show(visible: false);
      await expectStill();
      await show(onPage: false);
      await expectStill();
      await show(reduced: true);
      await expectStill();
      await show();
      await tester.pump(const Duration(milliseconds: 600));
      expect(motion.value, greaterThan(0));
      await show(active: false);
      await expectStill();
      await tester.pumpAndSettle();
    });
  }
}
