import 'package:flutter_test/flutter_test.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';

void main() {
  // The app's macOS build pads the whole app (and so the root overlay) down
  // 28px for the window title bar. The menu must still open right under its
  // button, not 28px lower.
  testWidgets('dropdown sits under its anchor when the overlay is offset',
      (tester) async {
    tester.view.physicalSize = const Size(800, 600);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      ShadcnApp(
        theme: ThemeData(colorScheme: ColorSchemes.lightZinc(), radius: 0.5),
        builder: (context, child) => Padding(
          padding: const EdgeInsets.only(top: 28),
          child: child,
        ),
        home: Scaffold(
          child: Align(
            alignment: Alignment.topRight,
            child: Padding(
              // Clear of the popover's 8px screen margin.
              padding: const EdgeInsets.only(right: 40),
              child: Builder(
                builder: (context) => OutlineButton(
                  key: const Key('anchor'),
                  onPressed: () => showDropdown(
                    context: context,
                    alignment: Alignment.topRight,
                    anchorAlignment: Alignment.bottomRight,
                    offset: const Offset(0, 4),
                    builder: (_) => const DropdownMenu(
                      key: Key('menu'),
                      children: [MenuButton(child: Text('New wallet'))],
                    ),
                  ),
                  child: const Text('More'),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.byKey(const Key('anchor')));
    // The follow ticker never settles: fixed pumps.
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    final anchor = tester.getRect(find.byKey(const Key('anchor')));
    final menu = tester.getRect(find.byKey(const Key('menu')));
    expect(menu.top, moreOrLessEquals(anchor.bottom + 4, epsilon: 1));
    expect(menu.right, moreOrLessEquals(anchor.right, epsilon: 1));
    // Desktop: phones open menus as a bottom sheet instead.
  }, variant: TargetPlatformVariant.only(TargetPlatform.macOS));
}
