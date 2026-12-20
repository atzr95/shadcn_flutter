import 'package:flutter/foundation.dart';

import '../../../shadcn_flutter.dart';

/// Look of floating lists: the [Select] popup and dropdown, context and
/// menubar menus, and (with [raisedTooltips]) [TooltipContainer]. Set it
/// with [ComponentTheme]; a null field keeps the package look.
class PopupTheme {
  /// Shadow under the list. Package default: none.
  final List<BoxShadow>? boxShadow;

  /// Corners. Package default: radiusLg for Select, radiusMd for menus.
  final BorderRadiusGeometry? borderRadius;

  /// Space between a Select trigger and its list, before scaling.
  /// Package default: 8. Menus take their offset from the caller.
  final double? selectGap;

  /// Tooltips on the popover fill with muted text, a border and
  /// [boxShadow], like the menus. Package default: the inverted fill.
  final bool raisedTooltips;

  const PopupTheme({
    this.boxShadow,
    this.borderRadius,
    this.selectGap,
    this.raisedTooltips = false,
  });

  @override
  bool operator ==(Object other) =>
      other is PopupTheme &&
      listEquals(other.boxShadow, boxShadow) &&
      other.borderRadius == borderRadius &&
      other.selectGap == selectGap &&
      other.raisedTooltips == raisedTooltips;

  @override
  int get hashCode => Object.hash(Object.hashAll(boxShadow ?? const []),
      borderRadius, selectGap, raisedTooltips);
}

class MenuPopup extends StatelessWidget {
  final double? surfaceOpacity;
  final double? surfaceBlur;
  final List<Widget> children;

  const MenuPopup({
    super.key,
    this.surfaceOpacity,
    this.surfaceBlur,
    required this.children,
  });

  Widget _buildIntrinsicContainer(Widget child, Axis direction, bool wrap) {
    if (!wrap) {
      return child;
    }
    if (direction == Axis.vertical) {
      return IntrinsicWidth(child: child);
    }
    return IntrinsicHeight(child: child);
  }

  @override
  Widget build(BuildContext context) {
    final data = Data.maybeOf<MenuGroupData>(context);
    final theme = Theme.of(context);
    final isSheetOverlay = SheetOverlayHandler.isSheetOverlay(context);
    final isDialogOverlay = DialogOverlayHandler.isDialogOverlay(context);
    final popupTheme = ComponentTheme.maybeOf<PopupTheme>(context);
    return SurfaceCard(
      borderRadius: popupTheme?.borderRadius ?? theme.borderRadiusMd,
      boxShadow: popupTheme?.boxShadow,
      filled: true,
      fillColor: theme.colorScheme.popover,
      borderColor: theme.colorScheme.border,
      surfaceBlur: surfaceBlur ?? theme.surfaceBlur,
      surfaceOpacity: surfaceOpacity ?? theme.surfaceOpacity,
      padding: isSheetOverlay
          ? const EdgeInsets.symmetric(vertical: 12, horizontal: 4) *
              theme.scaling
          : const EdgeInsets.all(4) * theme.scaling,
      child: SingleChildScrollView(
        scrollDirection: data?.direction ?? Axis.vertical,
        child: _buildIntrinsicContainer(
          Flex(
            direction: data?.direction ?? Axis.vertical,
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: children,
          ),
          data?.direction ?? Axis.vertical,
          !isSheetOverlay && !isDialogOverlay,
        ),
      ),
    ).normal();
  }
}
