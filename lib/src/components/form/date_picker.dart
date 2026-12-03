import '../../../shadcn_flutter.dart';

class DatePicker extends StatelessWidget {
  final DateTime? value;
  final ValueChanged<DateTime?>? onChanged;
  final Widget? placeholder;
  final PromptMode mode;
  final CalendarView? initialView;
  final AlignmentGeometry? popoverAlignment;
  final AlignmentGeometry? popoverAnchorAlignment;
  final EdgeInsetsGeometry? popoverPadding;
  final Widget? dialogTitle;
  final CalendarViewType? initialViewType;
  final DateStateBuilder? stateBuilder;

  /// How the field shows the picked date. Null: the localizations' long date
  /// ('December 3, 2026'). An app with a date format setting passes its own.
  final String Function(DateTime date)? formatDate;

  const DatePicker({
    super.key,
    required this.value,
    this.onChanged,
    this.placeholder,
    this.mode = PromptMode.dialog,
    this.initialView,
    this.popoverAlignment,
    this.popoverAnchorAlignment,
    this.popoverPadding,
    this.dialogTitle,
    this.initialViewType,
    this.stateBuilder,
    this.formatDate,
  });

  @override
  Widget build(BuildContext context) {
    ShadcnLocalizations localizations = ShadcnLocalizations.of(context);
    return ObjectFormField(
      dialogTitle: dialogTitle,
      popoverAlignment: popoverAlignment,
      popoverAnchorAlignment: popoverAnchorAlignment,
      popoverPadding: popoverPadding,
      value: value,
      onChanged: onChanged,
      placeholder: placeholder ?? Text(localizations.placeholderDatePicker),
      trailing: const Icon(Icons.calendar_today),
      builder: (context, value) {
        return Text(formatDate?.call(value) ??
            localizations.formatDateTime(value, showTime: false));
      },
      mode: mode,
      editorBuilder: (context, handler) {
        return DatePickerDialog(
          // Null lets the dialog open on the selected date's month, then now.
          initialView: initialView,
          initialViewType: initialViewType ?? CalendarViewType.date,
          selectionMode: CalendarSelectionMode.single,
          initialValue: handler.value == null
              ? null
              : CalendarValue.single(handler.value!),
          onChanged: (value) {
            handler.value =
                value == null ? null : (value as SingleCalendarValue).date;
          },
          stateBuilder: stateBuilder,
        );
      },
    );
  }
}

class DateTimeRange {
  final DateTime start;
  final DateTime end;

  DateTimeRange(this.start, this.end);

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is DateTimeRange && other.start == start && other.end == end;
  }

  @override
  int get hashCode => start.hashCode ^ end.hashCode;

  @override
  String toString() {
    return 'DateTimeRange{start: $start, end: $end}';
  }

  DateTimeRange copyWith({
    DateTime? start,
    DateTime? end,
  }) {
    return DateTimeRange(
      start ?? this.start,
      end ?? this.end,
    );
  }
}

class DateRangePicker extends StatelessWidget {
  final DateTimeRange? value;
  final ValueChanged<DateTimeRange?>? onChanged;
  final Widget? placeholder;
  final PromptMode mode;
  final CalendarView? initialView;
  final CalendarViewType? initialViewType;
  final AlignmentGeometry? popoverAlignment;
  final AlignmentGeometry? popoverAnchorAlignment;
  final EdgeInsetsGeometry? popoverPadding;
  final Widget? dialogTitle;
  final DateStateBuilder? stateBuilder;

  /// How the field shows each end of the range (see [DatePicker.formatDate]).
  final String Function(DateTime date)? formatDate;

  const DateRangePicker({
    super.key,
    required this.value,
    this.onChanged,
    this.placeholder,
    this.mode = PromptMode.dialog,
    this.initialView,
    this.popoverAlignment,
    this.popoverAnchorAlignment,
    this.popoverPadding,
    this.dialogTitle,
    this.initialViewType,
    this.stateBuilder,
    this.formatDate,
  });

  @override
  Widget build(BuildContext context) {
    ShadcnLocalizations localizations = ShadcnLocalizations.of(context);
    return ObjectFormField(
      popoverAlignment: popoverAlignment,
      popoverAnchorAlignment: popoverAnchorAlignment,
      popoverPadding: popoverPadding,
      value: value,
      mode: mode,
      onChanged: onChanged,
      dialogTitle: dialogTitle,
      placeholder: placeholder ?? Text(localizations.placeholderDatePicker),
      trailing: const Icon(Icons.calendar_month),
      builder: (context, value) {
        String day(DateTime d) =>
            formatDate?.call(d) ??
            localizations.formatDateTime(d, showTime: false);
        return Text('${day(value.start)} - ${day(value.end)}');
      },
      editorBuilder: (context, handler) {
        DateTimeRange? value = handler.value;
        return LayoutBuilder(builder: (context, constraints) {
          return DatePickerDialog(
            initialView: initialView,
            initialViewType: initialViewType ?? CalendarViewType.date,
            selectionMode: CalendarSelectionMode.range,
            viewMode: constraints.biggest.width < 500
                ? CalendarSelectionMode.single
                : CalendarSelectionMode.range,
            initialValue: value == null
                ? null
                : CalendarValue.range(value.start, value.end),
            onChanged: (value) {
              if (value == null) {
                handler.value = null;
              } else {
                final range = value.toRange();
                handler.value = DateTimeRange(range.start, range.end);
              }
            },
            stateBuilder: stateBuilder,
          );
        });
      },
    );
  }
}
