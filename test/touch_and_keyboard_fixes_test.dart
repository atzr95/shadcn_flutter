import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';
import 'package:shadcn_flutter/src/components/layout/focus_outline.dart';

Widget _app(Widget home, {bool dark = false}) => ShadcnApp(
      theme: ThemeData(
        colorScheme: dark ? ColorSchemes.darkZinc() : ColorSchemes.lightZinc(),
        radius: 0.5,
      ),
      home: home,
    );

void main() {
  testWidgets('TextFieldTheme sets a min height on bordered fields only',
      (tester) async {
    await tester.pumpWidget(_app(ComponentTheme(
      // Above the test font's natural field height.
      data: TextFieldTheme(minHeightOf: (_) => 80),
      child: const Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(key: Key('bordered')),
          TextField(key: Key('borderless'), border: false),
        ],
      ),
    )));
    expect(tester.getSize(find.byKey(const Key('bordered'))).height, 80);
    expect(tester.getSize(find.byKey(const Key('borderless'))).height,
        lessThan(80));

    // No theme: the natural height, as before.
    await tester.pumpWidget(_app(const Column(
      mainAxisSize: MainAxisSize.min,
      children: [TextField(key: Key('plain'))],
    )));
    expect(tester.getSize(find.byKey(const Key('plain'))).height, lessThan(80));
  });

  testWidgets('SelectTheme sets a min height, label centred, max kept',
      (tester) async {
    Widget select(String key, {BoxConstraints? constraints}) => Select<int>(
          key: Key(key),
          value: 1,
          constraints: constraints,
          onChanged: (_) {},
          itemBuilder: (_, v) => Text('Item $v', key: Key('$key-label')),
          children: const [SelectItemButton(value: 1, child: Text('Item 1'))],
        );
    Widget host() => SizedBox(
          width: 300,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              select('themed'),
              select('capped',
                  constraints: const BoxConstraints(maxHeight: 50)),
            ],
          ),
        );

    await tester.pumpWidget(_app(Center(
      child: ComponentTheme(
        data: SelectTheme(minHeightOf: (_) => 80, filled: true),
        child: host(),
      ),
    )));
    final box = tester.getRect(find.byKey(const Key('themed')));
    final trigger = find.descendant(
      of: find.byKey(const Key('themed')),
      matching: find.byType(Button),
    );
    final context = tester.element(trigger);
    final colors = Theme.of(context).colorScheme;
    final surface = tester.widget<Button>(trigger).style.decoration(context, {})
        as BoxDecoration;
    expect(surface.color, colors.card);
    expect((surface.border! as Border).top.color, colors.input);
    expect(box.height, 80);
    final label = tester.getRect(find.byKey(const Key('themed-label')));
    expect(label.center.dy, closeTo(box.center.dy, 1));
    // A caller's own max height wins over the theme.
    expect(tester.getSize(find.byKey(const Key('capped'))).height, 50);

    // No theme: the natural height, as before.
    await tester.pumpWidget(_app(Center(child: host())));
    expect(
        tester.getSize(find.byKey(const Key('themed'))).height, lessThan(80));
  });

  testWidgets('dark primary label is one weight heavier than light',
      (tester) async {
    // Text is pixel_snap's, so find.text does not match it.
    FontWeight? weight() => DefaultTextStyle.of(tester.element(
            find.byWidgetPredicate((w) => w is Text && w.data == 'Save')))
        .style
        .fontWeight;

    Widget button() => Center(
          child: PrimaryButton(onPressed: () {}, child: const Text('Save')),
        );
    await tester.pumpWidget(_app(button()));
    await tester.pumpAndSettle();
    final light = weight();
    await tester.pumpWidget(_app(button(), dark: true));
    await tester.pumpAndSettle();
    expect(weight(), FontWeight.values[light!.index + 1]);
  });

  group('dropdown menu focus', () {
    late FocusNode opener;

    Future<void> pumpMenu(WidgetTester tester) async {
      opener = FocusNode();
      addTearDown(opener.dispose);
      await tester.pumpWidget(_app(Center(
        child: Builder(
          builder: (context) => PrimaryButton(
            key: const Key('opener'),
            focusNode: opener,
            onPressed: () => showDropdown(
              context: context,
              builder: (_) => DropdownMenu(children: [
                MenuButton(
                  key: const Key('first'),
                  onPressed: (_) {},
                  child: const Text('First'),
                ),
                MenuButton(onPressed: (_) {}, child: const Text('Second')),
              ]),
            ),
            child: const Text('Open'),
          ),
        ),
      )));
    }

    // The item's own FocusOutline sits below the MenuButton key.
    bool itemRingOn(WidgetTester tester) => tester
        .widgetList<FocusOutline>(find.descendant(
          of: find.byKey(const Key('first')),
          matching: find.byType(FocusOutline),
        ))
        .any((outline) => outline.focused);

    testWidgets('Enter opens it on the first item, with a visible ring',
        (tester) async {
      await pumpMenu(tester);
      opener.requestFocus();
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(itemRingOn(tester), isTrue);
    });

    testWidgets('a click opens it with no item focused', (tester) async {
      await pumpMenu(tester);
      await tester.tap(find.byKey(const Key('opener')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('first')), findsOneWidget);
      expect(itemRingOn(tester), isFalse);
    });
  });

  testWidgets(
      'filled fields retain their focus ring and leave inline inputs alone',
      (tester) async {
    await tester.pumpWidget(_app(const ComponentTheme(
      data: TextFieldTheme(filled: true, style: TextStyle(fontSize: 15)),
      child: Column(children: [
        TextField(key: Key('field')),
        TextField(key: Key('inline'), border: false),
      ]),
    )));
    final field = find.byKey(const Key('field'));
    final colors = Theme.of(tester.element(field)).colorScheme;
    BoxDecoration surface() => tester
        .widgetList<Container>(
          find.descendant(of: field, matching: find.byType(Container)),
        )
        .map((w) => w.decoration)
        .whereType<BoxDecoration>()
        .first;
    expect(surface().color, colors.card);
    expect((surface().border! as Border).top.color, colors.input);
    final bounds = tester.getRect(field);
    expect(
        tester
            .widget<EditableText>(find.byType(EditableText).first)
            .style
            .fontSize,
        15);
    expect(
        tester
            .widget<EditableText>(find.byType(EditableText).last)
            .style
            .fontSize,
        isNot(15));
    await tester.tap(field);
    await tester.pump();
    expect((surface().border! as Border).top.color, colors.ring);
    expect((surface().border! as Border).top.width, 2);
    expect(tester.getRect(field), bounds);
  });

  testWidgets('reserving an error line keeps the next control in place',
      (tester) async {
    const next = Key('next');
    await tester.pumpWidget(_app(const Form(
      child: Column(children: [
        FormField<String>(
          key: FormKey<String>('name'),
          label: Text('Name'),
          validator: NotEmptyValidator(),
          reserveErrorSpace: true,
          showErrors: {FormValidationMode.submitted},
          child: TextField(),
        ),
        Text('Save', key: next),
      ]),
    )));
    final before = tester.getTopLeft(find.byKey(next));
    final result = tester.element(find.byKey(next)).submitForm() as SubmissionResult;
    expect(result.errors, isNotEmpty);
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(find.byKey(next)), before);
  });
}
