import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:pixel_snap/material.dart' as material;

import '../../../shadcn_flutter.dart';

/// Styles every bordered [TextField] under it. Set it high in the tree (an app
/// root) to give touch layouts a taller field.
class TextFieldTheme {
  /// Called with each field's own context; the field is at least this tall
  /// (border and padding included). Null result: the field's natural height.
  /// Borderless fields are left alone: they sit inside a row that owns its
  /// height (an inline form row), and a taller field would grow that row.
  final double? Function(BuildContext context)? minHeightOf;

  /// A card surface with a visible input border, even while empty.
  final bool filled;
  final TextStyle? style;

  const TextFieldTheme({this.minHeightOf, this.filled = false, this.style});

  @override
  bool operator ==(Object other) =>
      other is TextFieldTheme &&
      other.minHeightOf == minHeightOf &&
      other.filled == filled &&
      other.style == style;

  @override
  int get hashCode => Object.hash(minHeightOf, filled, style);
}

/// Marks the bordered [TextField]s under it as invalid: their border turns
/// the destructive color. [FormField] sets it while it shows an error; wrap a
/// field in it when the app shows the error itself.
class FieldErrorScope extends InheritedWidget {
  final bool hasError;

  const FieldErrorScope({
    super.key,
    required this.hasError,
    required super.child,
  });

  static bool of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<FieldErrorScope>()?.hasError ??
      false;

  @override
  bool updateShouldNotify(FieldErrorScope oldWidget) =>
      oldWidget.hasError != hasError;
}

// just wrap around the material.TextField widget
class TextField extends StatefulWidget {
  final TextEditingController? controller;
  final bool filled;
  final Widget? placeholder;
  final AlignmentGeometry? placeholderAlignment;
  final AlignmentGeometry? leadingAlignment;
  final AlignmentGeometry? trailingAlignment;
  final bool border;
  final Widget? leading;
  final Widget? trailing;
  final EdgeInsetsGeometry? padding;
  final ValueChanged<String>? onSubmitted;

  /// Called once each time the field loses focus, which includes the default
  /// Done (unfocus) and Next (move focus) keyboard actions.
  final VoidCallback? onEditingComplete;
  final FocusNode? focusNode;
  final VoidCallback? onTap;
  final bool enabled;
  final bool readOnly;
  final bool obscureText;
  final String obscuringCharacter;
  final String? initialValue;
  final int? maxLength;
  final MaxLengthEnforcement? maxLengthEnforcement;
  final int? maxLines;
  final int? minLines;
  final BorderRadiusGeometry? borderRadius;
  final TextAlign textAlign;
  final bool expands;
  final TextAlignVertical? textAlignVertical;
  final UndoHistoryController? undoController;
  final ValueChanged<String>? onChanged;
  final Iterable<String>? autofillHints;
  final void Function(PointerDownEvent event)? onTapOutside;
  final List<TextInputFormatter>? inputFormatters;
  final TextStyle? style;
  final EditableTextContextMenuBuilder? contextMenuBuilder;
  final bool useNativeContextMenu;
  final bool? isCollapsed;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final Clip clipBehavior;
  final bool autofocus;
  final WidgetStatesController? statesController;

  const TextField({
    super.key,
    this.controller,
    this.maxLength,
    this.maxLengthEnforcement,
    this.maxLines = 1,
    this.minLines,
    this.filled = false,
    this.placeholder,
    this.border = true,
    this.leading,
    this.trailing,
    this.padding,
    this.onSubmitted,
    this.onEditingComplete,
    this.focusNode,
    this.onTap,
    this.enabled = true,
    this.readOnly = false,
    this.obscureText = false,
    this.obscuringCharacter = '•',
    this.initialValue,
    this.borderRadius,
    this.keyboardType,
    this.textAlign = TextAlign.start,
    this.expands = false,
    this.textAlignVertical = TextAlignVertical.center,
    this.autofillHints,
    this.undoController,
    this.onChanged,
    this.onTapOutside,
    this.inputFormatters,
    this.style,
    this.contextMenuBuilder, //= _defaultContextMenuBuilder,
    this.useNativeContextMenu = false,
    this.isCollapsed,
    this.textInputAction,
    this.clipBehavior = Clip.hardEdge,
    this.autofocus = false,
    this.placeholderAlignment,
    this.leadingAlignment,
    this.trailingAlignment,
    this.statesController,
  });

/*   static Widget _defaultContextMenuBuilder(
      BuildContext context, EditableTextState editableTextState) {
    return buildEditableTextContextMenu(context, editableTextState);
  } */

  @override
  State<TextField> createState() => _TextFieldState();
}

class _TextFieldState extends State<TextField> with FormValueSupplier {
  final GlobalKey _key = GlobalKey();

  // Created only when the caller passes none; only these are disposed here.
  FocusNode? _localFocusNode;
  TextEditingController? _localController;
  UndoHistoryController? _localUndoController;
  WidgetStatesController? _localStatesController;

  FocusNode get _focusNode =>
      widget.focusNode ?? (_localFocusNode ??= FocusNode());
  TextEditingController get _controller =>
      widget.controller ?? (_localController ??= TextEditingController());
  UndoHistoryController get _undoHistoryController =>
      widget.undoController ??
      (_localUndoController ??= UndoHistoryController());
  WidgetStatesController get _statesController =>
      widget.statesController ??
      (_localStatesController ??= WidgetStatesController());

  @override
  void initState() {
    super.initState();
    if (widget.initialValue != null) {
      _controller.text = widget.initialValue!;
    }
    _focusNode.addListener(_onFocusChanged);
    _controller.addListener(_onValueChanged);
    // Seed the states the inner field sets in its own initState. Unseeded, a
    // node that is already focused makes that update notify the
    // ListenableBuilder above it while it builds (setState-during-build).
    _statesController
      ..update(WidgetState.focused, _focusNode.hasFocus)
      ..update(WidgetState.disabled, !widget.enabled);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    reportNewFormValue(
      _controller.text,
      (value) {
        _controller.text = value;
      },
    );
  }

  @override
  void didUpdateWidget(covariant TextField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.focusNode != oldWidget.focusNode) {
      // A local node is kept until dispose, like material.TextField does.
      (oldWidget.focusNode ?? _localFocusNode)?.removeListener(_onFocusChanged);
      _focusNode.addListener(_onFocusChanged);
    }
    if (widget.controller != oldWidget.controller) {
      final oldController = oldWidget.controller ?? _localController!;
      oldController.removeListener(_onValueChanged);
      if (widget.controller == null) {
        // Keep the text the user sees when the caller drops its controller.
        _localController = TextEditingController.fromValue(oldController.value);
      } else if (oldWidget.controller == null) {
        _localController?.dispose();
        _localController = null;
      }
      _controller.addListener(_onValueChanged);
    }
    if (widget.undoController != null && oldWidget.undoController == null) {
      _localUndoController?.dispose();
      _localUndoController = null;
    }
    if (widget.statesController != null && oldWidget.statesController == null) {
      _localStatesController?.dispose();
      _localStatesController = null;
    }
  }

  @override
  void dispose() {
    _focusNode.removeListener(_onFocusChanged);
    _controller.removeListener(_onValueChanged);
    _localFocusNode?.dispose();
    _localController?.dispose();
    _localUndoController?.dispose();
    _localStatesController?.dispose();
    super.dispose();
  }

  void _onFocusChanged() {
    if (!_focusNode.hasFocus) {
      widget.onEditingComplete?.call();
    }
  }

  void _onValueChanged() {
    reportNewFormValue(
      _controller.text,
      (value) {
        _controller.text = value;
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scaling = theme.scaling;
    final fieldTheme = widget.border
        ? ComponentTheme.maybeOf<TextFieldTheme>(context)
        : null;
    final filled = fieldTheme?.filled ?? false;
    final defaultTextStyle = DefaultTextStyle.of(context)
        .style
        .merge(theme.typography.small)
        .merge(theme.typography.normal)
        .copyWith(color: theme.colorScheme.foreground)
        .merge(fieldTheme?.style)
        .merge(widget.style);
    var maxLines = widget.maxLines;
    maxLines ??= widget.obscureText ? 1 : null;
    final minHeight = fieldTheme?.minHeightOf?.call(context);
    final hasError = widget.enabled && FieldErrorScope.of(context);
    return ListenableBuilder(
      listenable: _statesController,
      builder: (context, child) {
        final focused = widget.enabled &&
            _statesController.value.contains(WidgetState.focused);
        final colors = theme.colorScheme;
        return MouseRegion(
          cursor: widget.enabled ? SystemMouseCursors.text : SystemMouseCursors.basic,
          child: GestureDetector(
            onTap: widget.enabled ? () => _focusNode.requestFocus() : null,
            child: TextFieldTapRegion(
              enabled: widget.enabled,
              child: Container(
                // The row inside centres its children in the extra height.
                constraints: minHeight == null
                    ? null
                    : BoxConstraints(minHeight: minHeight),
                decoration: BoxDecoration(
                  borderRadius: optionallyResolveBorderRadius(context, widget.borderRadius) ?? BorderRadius.circular(theme.radiusMd),
                  color: filled && widget.enabled
                      ? colors.card
                      : filled || widget.filled ? colors.muted : null,
                  border: widget.border
                      ? Border.all(
                          color: hasError
                              ? colors.destructive
                              : focused
                                  ? colors.ring
                                  : colors.input,
                          // Grow the focus ring outwards so the text stays put.
                          width: focused && filled ? 2 : 1,
                          strokeAlign: focused && filled
                              ? BorderSide.strokeAlignCenter
                              : BorderSide.strokeAlignInside,
                        )
                      : null,
                ),
                padding: widget.padding ??
                    EdgeInsets.symmetric(
                      horizontal: 12 * scaling,
                      vertical: 8 * scaling,
                    ),
                child: child,
              ),
            ),
          ),
        );
      },
      child: Data.inherit(
        data: _statesController,
        child: Row(
          children: [
            if (widget.leading != null) Align(alignment: widget.leadingAlignment ?? Alignment.center, child: widget.leading!),
            if (widget.leading != null) SizedBox(width: 8 * scaling),
            Flexible(
              child: Stack(
                fit: StackFit.passthrough,
                // The placeholder's line can be taller than the dense field
                // box; clipping cut its descenders ('Add tag' read 'Add taq').
                clipBehavior: Clip.none,
                children: [
                  material.TextField(
                    key: _key,
                    contextMenuBuilder: widget.contextMenuBuilder == null
                        ? null
                        : widget.useNativeContextMenu && !kIsWeb
                            ? (context, editableTextState) {
                                return material.AdaptiveTextSelectionToolbar.editableText(
                                  editableTextState: editableTextState,
                                );
                              }
                            : widget.contextMenuBuilder,
                    clipBehavior: widget.clipBehavior,
                    statesController: _statesController,
                    inputFormatters: widget.inputFormatters,
                    onTapOutside: widget.onTapOutside,
                    onChanged: widget.onChanged,
                    keyboardType: widget.keyboardType,
                    textAlign: widget.textAlign,
                    obscureText: widget.obscureText,
                    autofocus: widget.autofocus,
                    obscuringCharacter: widget.obscuringCharacter,
                    enabled: widget.enabled,
                    readOnly: widget.readOnly,
                    maxLength: widget.maxLength,
                    maxLengthEnforcement: widget.maxLengthEnforcement,
                    maxLines: maxLines,
                    onTap: widget.onTap,
                    focusNode: _focusNode,
                    onSubmitted: widget.onSubmitted,
                    // onEditingComplete is not passed: _onFocusChanged fires it
                    // once on blur, and leaving it null keeps the default
                    // Done (unfocus) / Next (nextFocus) behavior.
                    undoController: _undoHistoryController,
                    textInputAction: widget.textInputAction,
                    autofillHints: widget.autofillHints,
                    minLines: widget.minLines,
                    buildCounter: (context, {required currentLength, required isFocused, required maxLength}) {
                      return null;
                    },
                    controller: _controller,
                    style: defaultTextStyle,
                    expands: widget.expands,
                    textAlignVertical: widget.textAlignVertical,
                    decoration: material.InputDecoration(
                      isCollapsed: widget.isCollapsed,
                      // prefixIcon: widget.leading,
                      // suffixIcon: widget.trailing,
                      isDense: true,
                      border: material.InputBorder.none,
                      hoverColor: Colors.transparent,
                      focusedBorder: material.InputBorder.none,
                      enabledBorder: material.InputBorder.none,
                      disabledBorder: material.InputBorder.none,
                      errorBorder: material.InputBorder.none,
                      focusedErrorBorder: material.InputBorder.none,
                      contentPadding: const EdgeInsets.symmetric(
                        vertical: 4,
                      ),
                    ),
                    cursorColor: theme.colorScheme.primary,
                    cursorWidth: 1,
                  ),
                  if (widget.placeholder != null)
                    Positioned.fill(
                      child: ListenableBuilder(
                        listenable: _controller,
                        builder: (context, child) {
                          return IgnorePointer(
                            child: Visibility(
                              visible: _controller.text.isEmpty,
                              child: Container(
                                padding: const EdgeInsets.symmetric(vertical: 1),
                                // Start, not left: in a right-to-left field the
                                // placeholder sits where typing starts.
                                alignment: widget.placeholderAlignment ?? AlignmentDirectional.centerStart,
                                child: DefaultTextStyle(
                                  style: defaultTextStyle.merge(theme.typography.normal).merge(theme.typography.small).copyWith(
                                        color: theme.colorScheme.mutedForeground,
                                      ),
                                  // The default clip cut descenders when the
                                  // line is taller than this box ('Add taq').
                                  overflow: TextOverflow.visible,
                                  child: widget.placeholder!,
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    )
                ],
              ),
            ),
            if (widget.trailing != null) SizedBox(width: 8 * scaling),
            if (widget.trailing != null) Align(alignment: widget.trailingAlignment ?? Alignment.center, child: widget.trailing!),
          ],
        ),
      ),
    );
  }
}
