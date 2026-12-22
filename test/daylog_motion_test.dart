import 'package:daylog/core/motion/daylog_motion.dart';
import 'package:daylog/shared/widgets/daylog_motion_widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('DaylogMotion core system', () {
    test('spring curves start at 0, finish at 1, and stay bounded', () {
      for (final curve in [DaylogMotion.springPop, DaylogMotion.springFluid]) {
        expect(curve.transform(0.0), 0.0);
        expect(curve.transform(1.0), 1.0);
        for (var i = 1; i < 10; i++) {
          final v = curve.transform(i / 10.0);
          expect(v, greaterThan(0.0));
          expect(v, lessThan(1.15));
        }
      }
    });

    test('staggerDelayFor scales linearly and caps cleanly at maxStaggerDelay',
        () {
      expect(DaylogMotion.staggerDelayFor(0), Duration.zero);
      expect(DaylogMotion.staggerDelayFor(1), DaylogMotion.staggerStep);
      expect(
        DaylogMotion.staggerDelayFor(20),
        DaylogMotion.maxStaggerDelay,
      );
    });

    testWidgets('resolveDuration returns Duration.zero under reduced motion',
        (tester) async {
      Duration? normalResolved;
      Duration? reducedResolved;

      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) {
              normalResolved = DaylogMotion.resolveDuration(
                context,
                DaylogMotion.standard,
              );
              return MediaQuery(
                data: const MediaQueryData(disableAnimations: true),
                child: Builder(
                  builder: (reducedCtx) {
                    reducedResolved = DaylogMotion.resolveDuration(
                      reducedCtx,
                      DaylogMotion.standard,
                    );
                    return const SizedBox.shrink();
                  },
                ),
              );
            },
          ),
        ),
      );

      expect(normalResolved, DaylogMotion.standard);
      expect(reducedResolved, Duration.zero);
    });
  });

  group('DaylogMotion reusable widgets', () {
    testWidgets('DaylogSpringPress triggers onTap and disposes cleanly',
        (tester) async {
      var tapped = false;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Center(
              child: DaylogSpringPress(
                onTap: () => tapped = true,
                child: const Padding(
                  padding: EdgeInsets.all(16),
                  child: Text('Spring target'),
                ),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Spring target'));
      await tester.pumpAndSettle();
      expect(tapped, isTrue);
    });

    testWidgets(
      'DaylogLiquidGlassSurface omits BackdropFilter under reduced motion',
      (tester) async {
        await tester.pumpWidget(
          const MaterialApp(
            home: Scaffold(
              body: DaylogLiquidGlassSurface(
                child: Text('Glass child'),
              ),
            ),
          ),
        );
        expect(find.byType(BackdropFilter), findsOneWidget);

        await tester.pumpWidget(
          const MaterialApp(
            home: MediaQuery(
              data: MediaQueryData(disableAnimations: true),
              child: Scaffold(
                body: DaylogLiquidGlassSurface(
                  child: Text('Glass child'),
                ),
              ),
            ),
          ),
        );
        expect(find.byType(BackdropFilter), findsNothing);
      },
    );

    testWidgets(
      'DaylogAnimatedNumber, DaylogAnimatedBmiBar, and DaylogShimmer render and update smoothly',
      (tester) async {
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: Column(
                children: [
                  DaylogAnimatedNumber(
                    value: 24.2,
                    builder: (_, v) => Text(v.toStringAsFixed(1)),
                  ),
                  const DaylogAnimatedBmiBar(
                    bmi: 24.2,
                    accentColor: Colors.teal,
                  ),
                  const DaylogStaggeredReveal(
                    index: 2,
                    child: Text('Revealed item'),
                  ),
                  const DaylogShimmer(
                    child: SizedBox(width: 100, height: 12),
                  ),
                ],
              ),
            ),
          ),
        );

        await tester.pump(const Duration(milliseconds: 700));
        expect(find.text('24.2'), findsOneWidget);
        expect(find.text('Revealed item'), findsOneWidget);
      },
    );

    testWidgets('showDaylogFeedback displays animated floating SnackBar',
        (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () => showDaylogFeedback(
                  context,
                  message: 'Saved smoothly',
                ),
                child: const Text('Trigger'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Trigger'));
      await tester.pumpAndSettle();
      expect(find.text('Saved smoothly'), findsOneWidget);
    });
  });
}
