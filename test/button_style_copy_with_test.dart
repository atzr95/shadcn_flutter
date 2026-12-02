import 'package:flutter_test/flutter_test.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';

void main() {
  // A ButtonGroup restyles its buttons with copyWith (rounded corners). A
  // fill the caller set with an earlier copyWith must survive that.
  testWidgets('a second copyWith keeps the first one\'s change',
      (tester) async {
    late Decoration decoration;
    await tester.pumpWidget(
      ShadcnApp(
        theme: ThemeData(colorScheme: ColorSchemes.lightZinc(), radius: 0.5),
        home: Builder(
          builder: (context) {
            final style = const ButtonStyle.outline()
                .copyWith(
                  decoration: (context, states, d) =>
                      (d as BoxDecoration).copyWith(color: Colors.white),
                )
                .copyWith(
                  decoration: (context, states, d) => (d as BoxDecoration)
                      .copyWith(borderRadius: BorderRadius.zero),
                );
            decoration = style.decoration(context, {});
            return const SizedBox();
          },
        ),
      ),
    );
    final box = decoration as BoxDecoration;
    expect(box.color, Colors.white);
    expect(box.borderRadius, BorderRadius.zero);
  });
}
