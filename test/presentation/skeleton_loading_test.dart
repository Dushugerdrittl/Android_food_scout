import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:scout_analysis/presentation/widgets/skeleton_loading.dart';

void main() {
  testWidgets(
    'product loading skeleton shares one shimmer and honors reduced motion',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: MediaQuery(
            data: const MediaQueryData(disableAnimations: true),
            child: const ProductDetailSkeleton(),
          ),
        ),
      );

      expect(find.byType(Shimmer), findsOneWidget);
      expect(find.byType(ShimmerBox), findsWidgets);
      await tester.pumpAndSettle();
    },
  );

  testWidgets('shimmer pauses and resumes when reduced motion changes', (
    tester,
  ) async {
    var disableAnimations = true;

    Widget buildShimmer() {
      return Theme(
        data: ThemeData(),
        child: MediaQuery(
          data: MediaQueryData(disableAnimations: disableAnimations),
          child: const Shimmer(child: SizedBox(width: 100, height: 100)),
        ),
      );
    }

    await tester.pumpWidget(buildShimmer());
    expect(tester.binding.transientCallbackCount, 0);

    disableAnimations = false;
    await tester.pumpWidget(buildShimmer());
    expect(tester.binding.transientCallbackCount, greaterThan(0));

    disableAnimations = true;
    await tester.pumpWidget(buildShimmer());
    expect(tester.binding.transientCallbackCount, 0);

    await tester.pumpWidget(const SizedBox.shrink());
  });
}
