import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:workout_tracker/core/animations/animated_count.dart';
import 'package:workout_tracker/core/animations/fade_slide_in.dart';

void main() {
  Widget wrap(Widget child) =>
      Directionality(textDirection: TextDirection.ltr, child: child);

  testWidgets('FadeSlideIn starts hidden and ends fully visible in place',
      (tester) async {
    await tester.pumpWidget(
      wrap(const FadeSlideIn(index: 3, child: Text('hello'))),
    );
    expect(tester.widget<Opacity>(find.byType(Opacity)).opacity, 0);

    await tester.pumpAndSettle();
    expect(tester.widget<Opacity>(find.byType(Opacity)).opacity, 1);
    final transform = tester.widget<Transform>(find.byType(Transform));
    expect(transform.transform.getTranslation().y, 0);
  });

  testWidgets('later items wait longer than earlier ones', (tester) async {
    await tester.pumpWidget(
      wrap(
        const Column(
          children: [
            FadeSlideIn(index: 0, child: Text('first')),
            FadeSlideIn(index: 6, child: Text('later')),
          ],
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 200));
    final opacities = tester
        .widgetList<Opacity>(find.byType(Opacity))
        .map((o) => o.opacity)
        .toList();
    expect(opacities[0], greaterThan(opacities[1]));
    await tester.pumpAndSettle();
  });

  testWidgets('AnimatedCount counts up and lands on the exact value',
      (tester) async {
    await tester.pumpWidget(
      wrap(AnimatedCount(value: 408, format: (v) => '${v.round()}')),
    );
    expect(find.text('0'), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('408'), findsNothing);
    await tester.pumpAndSettle();
    expect(find.text('408'), findsOneWidget);
  });
}
