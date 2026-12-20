import 'package:flutter/foundation.dart'
    show debugDefaultTargetPlatformOverride;
import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter/services.dart' show LogicalKeyboardKey;
import 'package:flutter_test/flutter_test.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';

Widget _app(Widget child) {
  return ShadcnApp(
    theme: ThemeData(colorScheme: ColorSchemes.darkZinc(), radius: 0.5),
    home: Scaffold(child: Center(child: child)),
  );
}

void main() {
  testWidgets('MultiSelect reports popup changes to its Form', (tester) async {
    const key = FormKey<List<String>>('tags');
    final controller = FormController();
    addTearDown(controller.dispose);
    var value = <String>[];

    await tester.pumpWidget(_app(
      Form(
        controller: controller,
        child: FormEntry<List<String>>(
          key: key,
          child: StatefulBuilder(
            builder: (context, setState) => MultiSelect<String>(
              value: value,
              popoverContext: context,
              itemBuilder: (context, item) => Text(item),
              onChanged: (v) => setState(() => value = v),
              children: const [
                SelectItemButton(value: 'a', child: Text('Apple')),
                SelectItemButton(value: 'b', child: Text('Banana')),
              ],
            ),
          ),
        ),
      ),
    ));

    await tester.tap(find.byType(MultiSelect<String>));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    await tester.tap(find.byWidgetPredicate(
        (w) => w is SelectItemButton<String> && w.value == 'b'));
    await tester.pump(const Duration(milliseconds: 500));

    expect(value, ['b']);
    expect(controller.values[key], ['b']);
  });

  testWidgets('single Calendar keeps the selected day when it is tapped again',
      (tester) async {
    final date = DateTime(2024, 5, 10);
    CalendarValue? changed;
    await tester.pumpWidget(_app(Calendar(
      view: CalendarView(2024, 5),
      value: CalendarValue.single(date),
      selectionMode: CalendarSelectionMode.single,
      onChanged: (v) => changed = v,
    )));

    await tester.tap(_text('10'));

    expect(changed, CalendarValue.single(date));
  });

  testWidgets('calendar month header is tall enough for its label',
      (tester) async {
    // Large system text makes the label taller than the old fixed 32px
    // header (16px after padding), which clipped descenders like "y".
    await tester.pumpWidget(MediaQuery(
      data: const MediaQueryData(textScaler: TextScaler.linear(1.5)),
      child: _app(DatePickerDialog(
        initialView: CalendarView(2026, 1),
        initialViewType: CalendarViewType.date,
        selectionMode: CalendarSelectionMode.single,
      )),
    ));
    await tester.pumpAndSettle();
    final label = tester.allRenderObjects
        .whereType<RenderParagraph>()
        .firstWhere((p) => p.text.toPlainText() == 'January 2026');
    expect(label.size.height,
        greaterThanOrEqualTo(label.getMaxIntrinsicHeight(double.infinity)));
  });

  testWidgets('CalendarTheme.cellSize sizes the day cells', (tester) async {
    Future<Size> dayCell(CalendarTheme theme) async {
      await tester.pumpWidget(_app(ComponentTheme(
        data: theme,
        child: Calendar(
          view: CalendarView(2024, 5),
          selectionMode: CalendarSelectionMode.single,
        ),
      )));
      return tester.getSize(find
          .ancestor(of: _text('10'), matching: find.byType(CalendarItem))
          .first);
    }

    final unset = await dayCell(const CalendarTheme());
    final scaling = Theme.of(tester.element(find.byType(Calendar))).scaling;
    expect(unset, Size.square(32 * scaling));
    expect(
        await dayCell(const CalendarTheme(cellSize: 44)), const Size(44, 44));
    // cellSizeOf runs at the calendar; cellSize wins when both are set.
    expect(await dayCell(CalendarTheme(cellSizeOf: (_) => 40)),
        const Size(40, 40));
    expect(await dayCell(CalendarTheme(cellSize: 44, cellSizeOf: (_) => 40)),
        const Size(44, 44));
  });

  testWidgets('DatePicker opens on the selected date\'s month', (tester) async {
    final year = DateTime.now().year - 2;
    await tester.pumpWidget(_app(DatePicker(
      value: DateTime(year, 3, 10),
      onChanged: (_) {},
    )));

    await tester.tap(find.byType(DatePicker));
    await tester.pumpAndSettle();

    expect(_text('March $year'), findsOneWidget);
  });

  testWidgets('MonthCalendar keeps a month with a mid-month minimum enabled',
      (tester) async {
    final min = DateTime(2024, 5, 15);
    final tapped = <int>[];
    await tester.pumpWidget(_app(MonthCalendar(
      value: CalendarView(2024, 5),
      onChanged: (view) => tapped.add(view.month),
      stateBuilder: (date) =>
          date.isBefore(min) ? DateState.disabled : DateState.enabled,
    )));

    await tester.tap(_text('Apr'), warnIfMissed: false);
    await tester.tap(_text('May'));

    expect(tapped, [5]);
  });

  testWidgets('Checkbox takes near-miss taps but not a neighbour\'s',
      (tester) async {
    final taps = <String>[];
    Widget box(String id) => Checkbox(
          state: CheckboxState.unchecked,
          onChanged: (_) => taps.add(id),
        );
    await tester.pumpWidget(_app(SizedBox(
      height: 200,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [box('a'), box('b')],
      ),
    )));
    final a = tester.getRect(find.byType(Checkbox).first);

    // 10px above A: outside its 16px box, inside its 44px target.
    await tester.tapAt(a.topCenter - const Offset(0, 10));
    // Inside A's box, but also inside B's widened target.
    await tester.tapAt(a.bottomCenter - const Offset(0, 2));

    expect(taps, ['a', 'a']);
  });

  testWidgets('Switch takes near-miss taps', (tester) async {
    bool? changed;
    await tester.pumpWidget(_app(Switch(
      value: false,
      onChanged: (v) => changed = v,
    )));
    final rect = tester.getRect(find.byType(Switch));

    // The scaled track is 25px tall, so its 44px target reaches 9.5px above.
    await tester.tapAt(rect.topCenter - const Offset(0, 8));

    expect(changed, isTrue);
  });

  testWidgets('Escape closes an open Select popup', (tester) async {
    // Desktop: a Select opens a popover there (a sheet on mobile).
    debugDefaultTargetPlatformOverride = TargetPlatform.macOS;
    await tester.pumpWidget(_app(
      Builder(
        builder: (context) => Select<String>(
          value: 'a',
          popoverContext: context,
          itemBuilder: (context, item) => Text(item),
          onChanged: (_) {},
          children: const [
            SelectItemButton(value: 'a', child: Text('Apple')),
            SelectItemButton(value: 'b', child: Text('Banana')),
          ],
        ),
      ),
    ));
    // pump, not pumpAndSettle: an open popover follows its anchor each frame.
    await tester.tap(find.byType(Select<String>));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(_text('Banana'), findsOneWidget);

    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 400));
    expect(_text('Banana'), findsNothing);
    // Reset in the test body: the framework checks it before tear-downs run.
    debugDefaultTargetPlatformOverride = null;
  });

  testWidgets('PopupTheme sets the Select popup gap and shadow',
      (tester) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.macOS;
    const shadow = [BoxShadow(color: Color(0x80000000), blurRadius: 20)];
    await tester.pumpWidget(_app(
      ComponentTheme(
        data: const PopupTheme(selectGap: 2, boxShadow: shadow),
        // A fixed trigger near the top: the list then opens below it.
        child: Align(
          alignment: Alignment.topCenter,
          child: SizedBox(
            width: 200,
            height: 40,
            child: Builder(
              builder: (context) => Select<String>(
                value: 'a',
                popoverContext: context,
                itemBuilder: (context, item) => Text(item),
                onChanged: (_) {},
                children: const [
                  SelectItemButton(value: 'a', child: Text('Apple')),
                ],
              ),
            ),
          ),
        ),
      ),
    ));
    await tester.tap(find.byType(Select<String>));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    final card = find.descendant(
        of: find.byType(SelectPopup<String>),
        matching: find.byType(SurfaceCard));
    expect(tester.widget<SurfaceCard>(card).boxShadow, shadow);
    expect(
        tester.getRect(card).top -
            tester.getRect(find.byType(Select<String>)).bottom,
        moreOrLessEquals(2, epsilon: 0.5));
    debugDefaultTargetPlatformOverride = null;
  });
}

Finder _text(String data) =>
    find.byWidgetPredicate((w) => w is Text && w.data == data);
