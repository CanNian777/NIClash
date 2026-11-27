import 'package:fl_clash/widgets/launch_reveal.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

class _LifecycleProbe extends StatefulWidget {
  const _LifecycleProbe({required this.onInit, required this.onDispose});

  final VoidCallback onInit;
  final VoidCallback onDispose;

  @override
  State<_LifecycleProbe> createState() => _LifecycleProbeState();
}

class _LifecycleProbeState extends State<_LifecycleProbe> {
  var _counter = 0;

  void increment() => setState(() => _counter++);

  @override
  void initState() {
    super.initState();
    widget.onInit();
  }

  @override
  void dispose() {
    widget.onDispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Text('NIClash:$_counter');
}

void main() {
  testWidgets(
    'settles at opacity 1 and scale 1 without remounting or losing child state',
    (tester) async {
      var inits = 0;
      var disposes = 0;

      await tester.pumpWidget(
        Directionality(
          textDirection: TextDirection.ltr,
          child: LaunchReveal(
            child: _LifecycleProbe(
              onInit: () => inits++,
              onDispose: () => disposes++,
            ),
          ),
        ),
      );

      final probeState = tester.state<_LifecycleProbeState>(
        find.byType(_LifecycleProbe),
      );
      probeState.increment();
      await tester.pump();
      expect(find.text('NIClash:1'), findsOneWidget);

      await tester.pumpAndSettle();

      expect(inits, 1);
      expect(disposes, 0);
      expect(find.text('NIClash:1'), findsOneWidget);

      final fade = tester.widget<FadeTransition>(find.byType(FadeTransition));
      final scale = tester.widget<ScaleTransition>(
        find.byType(ScaleTransition),
      );
      expect(fade.opacity.value, 1.0);
      expect(scale.scale.value, 1.0);
    },
  );

  testWidgets('starts settled at 1.0 immediately when animations are disabled', (
    tester,
  ) async {
    var inits = 0;

    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(disableAnimations: true),
        child: Directionality(
          textDirection: TextDirection.ltr,
          child: LaunchReveal(
            child: _LifecycleProbe(onInit: () => inits++, onDispose: () {}),
          ),
        ),
      ),
    );

    expect(inits, 1);
    final fade = tester.widget<FadeTransition>(find.byType(FadeTransition));
    final scale = tester.widget<ScaleTransition>(find.byType(ScaleTransition));
    expect(fade.opacity.value, 1.0);
    expect(scale.scale.value, 1.0);
  });
}
