import 'package:fl_clash/widgets/launch_reveal.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('keeps the same child element when the animation settles', (
    tester,
  ) async {
    await tester.pumpWidget(
      const Directionality(
        textDirection: TextDirection.ltr,
        child: LaunchReveal(child: Text('NIClash')),
      ),
    );

    final child = finderElement(tester);
    expect(
      tester.widget<FadeTransition>(find.byType(FadeTransition)).opacity.value,
      0,
    );

    await tester.pumpAndSettle();

    expect(finderElement(tester), same(child));
    expectShown(tester);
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

    expectShown(tester);
  });
}

Element finderElement(WidgetTester tester) =>
    tester.element(find.text('NIClash'));

void expectShown(WidgetTester tester) {
  expect(
    tester.widget<FadeTransition>(find.byType(FadeTransition)).opacity.value,
    1,
  );
  expect(
    tester.widget<ScaleTransition>(find.byType(ScaleTransition)).scale.value,
    1,
  );
}
