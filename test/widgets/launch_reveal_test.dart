import 'package:fl_clash/widgets/launch_reveal.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('animates smoothly and settles to plain child', (tester) async {
    await tester.pumpWidget(
      const Directionality(
        textDirection: TextDirection.ltr,
        child: LaunchReveal(child: Text('NIClash')),
      ),
    );

    expect(find.byType(FadeTransition), findsOneWidget);
    expect(find.byType(ScaleTransition), findsOneWidget);

    await tester.pumpAndSettle();

    expect(find.text('NIClash'), findsOneWidget);
    expect(find.byType(FadeTransition), findsNothing);
    expect(find.byType(ScaleTransition), findsNothing);
  });

  testWidgets('skips animation immediately when animations are disabled', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MediaQuery(
        data: MediaQueryData(disableAnimations: true),
        child: Directionality(
          textDirection: TextDirection.ltr,
          child: LaunchReveal(child: Text('NIClash')),
        ),
      ),
    );

    expect(find.text('NIClash'), findsOneWidget);
    expect(find.byType(FadeTransition), findsNothing);
    expect(find.byType(ScaleTransition), findsNothing);
  });
}
