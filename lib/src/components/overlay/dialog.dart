import 'package:pixel_snap/pixel_snap.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';

class ModalContainer extends StatelessWidget {
  static bool shouldClipSurface(double? surfaceOpacity) {
    if (surfaceOpacity == null) {
      return true;
    }
    return surfaceOpacity < 1;
  }

  final Widget child;
  final BorderRadiusGeometry borderRadius;
  final EdgeInsetsGeometry padding;
  final Color barrierColor;
  final Animation<double>? fadeAnimation;
  final bool modal;
  final bool surfaceClip;

  const ModalContainer({
    super.key,
    this.modal = true,
    this.surfaceClip = true,
    this.borderRadius = BorderRadius.zero,
    this.barrierColor = const Color.from(alpha: 0.8, blue: 0, green: 0, red: 0),
    this.padding = EdgeInsets.zero,
    this.fadeAnimation,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    if (!modal) {
      return child;
    }
    var textDirection = Directionality.of(context);
    var resolvedBorderRadius = borderRadius.resolve(textDirection);
    var resolvedPadding = padding.resolve(textDirection);
    var snap = PixelSnap.of(context);
    Widget paintWidget = CustomPaint(
      painter: SurfaceBarrierPainter(
        clip: surfaceClip,
        borderRadius: resolvedBorderRadius.pixelSnap(snap),
        barrierColor: barrierColor,
        padding: resolvedPadding.pixelSnap(snap),
      ),
    );
    if (fadeAnimation != null) {
      paintWidget = FadeTransition(
        opacity: fadeAnimation!,
        child: paintWidget,
      );
    }
    return RepaintBoundary(
      child: Stack(
        fit: StackFit.passthrough,
        children: [
          if (!surfaceClip)
            Positioned.fill(
              child: IgnorePointer(
                child: paintWidget,
              ),
            ),
          child,
          if (surfaceClip)
            Positioned.fill(
              child: IgnorePointer(
                child: paintWidget,
              ),
            ),
        ],
      ),
    );
  }
}

class SurfaceBarrierPainter extends CustomPainter {
  // Big enough to cover any screen around the card, small enough for the
  // GPU's 32-bit floats: at 1e9 they round to ~64px, the barrier's triangles
  // stopped meeting and a diagonal seam showed across the screen.
  static const double bigSize = 100000;
  static const bigScreen = Size(bigSize, bigSize);
  static const bigOffset = Offset(-bigSize / 2, -bigSize / 2);

  final bool clip;
  final BorderRadius borderRadius;
  final Color barrierColor;
  final EdgeInsets padding;

  SurfaceBarrierPainter({
    required this.clip,
    required this.borderRadius,
    required this.barrierColor,
    this.padding = EdgeInsets.zero,
  });

  Rect _padRect(Rect rect) {
    return Rect.fromLTRB(
      rect.left + padding.left,
      rect.top + padding.top,
      rect.right - padding.right,
      rect.bottom - padding.bottom,
    );
  }

  @override
  void paint(Canvas canvas, Size size) {
    final Paint paint = Paint()
      ..color = barrierColor
      ..style = PaintingStyle.fill;

    if (clip) {
      // The barrier with a card-shaped hole, drawn as one shape instead of
      // an even-odd clip path.
      canvas.drawDRRect(
        RRect.fromRectAndRadius(bigOffset & bigScreen, Radius.zero),
        RRect.fromRectAndCorners(
          _padRect(Offset.zero & size),
          topLeft: borderRadius.topLeft,
          topRight: borderRadius.topRight,
          bottomLeft: borderRadius.bottomLeft,
          bottomRight: borderRadius.bottomRight,
        ),
        paint,
      );
      return;
    }
    canvas.drawRect(bigOffset & bigScreen, paint);
  }

  @override
  bool shouldRepaint(covariant SurfaceBarrierPainter oldDelegate) {
    return oldDelegate.borderRadius != borderRadius ||
        oldDelegate.barrierColor != barrierColor ||
        oldDelegate.padding != padding ||
        oldDelegate.clip != clip;
  }
}

class DialogRoute<T> extends RawDialogRoute<T> {
  final CapturedData? data;
  final AlignmentGeometry alignment;
  DialogRoute({
    required BuildContext context,
    required WidgetBuilder builder,
    CapturedThemes? themes,
    super.barrierColor = const Color.fromRGBO(0, 0, 0, 0),
    super.barrierDismissible,
    String? barrierLabel,
    bool useSafeArea = true,
    super.settings,
    super.anchorPoint,
    super.traversalEdgeBehavior,
    required this.alignment,
    required super.transitionBuilder,
    this.data,
  }) : super(
          pageBuilder: (BuildContext buildContext, Animation<double> animation,
              Animation<double> secondaryAnimation) {
            final Widget pageChild = Builder(
              builder: (context) {
                //final theme = Theme.of(context);
                //final scaling = theme.scaling;
                return builder(context);

                /*   Padding(
                  padding: const EdgeInsets.all(16) * scaling,
                  child: builder(context),
                ); */
              },
            );
            Widget dialog = themes?.wrap(pageChild) ?? pageChild;
            if (data != null) {
              dialog = data.wrap(dialog);
            }
            if (useSafeArea) {
              dialog = SafeArea(child: dialog);
            }
            return dialog;
          },
          barrierLabel: barrierLabel ?? 'Dismiss',
          transitionDuration: _isTopEdge(alignment)
              ? const Duration(milliseconds: 240)
              : const Duration(milliseconds: 200),
        );

  // Leaving is quicker than arriving, so a closed dialog gets out of the way.
  @override
  Duration get reverseTransitionDuration => _isTopEdge(alignment)
      ? const Duration(milliseconds: 180)
      : const Duration(milliseconds: 150);
}

/// A dialog pinned to the top edge (a form or picker) rather than centred.
bool _isTopEdge(AlignmentGeometry alignment) =>
    alignment.resolve(TextDirection.ltr).y <= -1;

/// How a dialog comes and goes. A top-edge dialog drops 12 px from the top
/// edge and fades in; a centred one (a short confirm) grows from 95%. Both
/// leave the way they came, faster (see DialogRoute). With the system's
/// reduce-motion setting it only fades.
Widget _buildShadcnDialogTransitions(
    BuildContext context,
    BorderRadiusGeometry borderRadius,
    AlignmentGeometry alignment,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child) {
  final curved = CurvedAnimation(
    parent: animation,
    curve: Curves.easeOutCubic,
    reverseCurve: Curves.easeInCubic,
  );
  Widget moved = FadeTransition(opacity: curved, child: child);
  final reduced = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
  if (!reduced) {
    moved = _isTopEdge(alignment)
        ? AnimatedBuilder(
            animation: curved,
            child: moved,
            builder: (context, child) => Transform.translate(
              offset: Offset(0, -12 * (1 - curved.value)),
              child: child,
            ),
          )
        : ScaleTransition(
            scale: curved.drive(Tween<double>(begin: 0.95, end: 1.0)),
            child: moved,
          );
  }
  return Align(alignment: alignment, child: moved);
}

Future<T?> showDialog<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  bool useRootNavigator = true,
  bool barrierDismissible = true,
  Color? barrierColor,
  String? barrierLabel,
  bool useSafeArea = false,
  RouteSettings? routeSettings,
  Offset? anchorPoint,
  TraversalEdgeBehavior? traversalEdgeBehavior,
  AlignmentGeometry? alignment,
}) {
  var navigatorState = Navigator.of(
    context,
    rootNavigator: useRootNavigator,
  );
  final CapturedThemes themes =
      InheritedTheme.capture(from: context, to: navigatorState.context);
  final CapturedData data =
      Data.capture(from: context, to: navigatorState.context);
  var dialogRoute = DialogRoute<T>(
    context: context,
    builder: builder,
    themes: themes,
    barrierDismissible: barrierDismissible,
    barrierColor: barrierColor ?? const Color.fromRGBO(0, 0, 0, 0),
    barrierLabel: barrierLabel,
    useSafeArea: useSafeArea,
    settings: routeSettings,
    anchorPoint: anchorPoint,
    data: data,
    traversalEdgeBehavior:
        traversalEdgeBehavior ?? TraversalEdgeBehavior.closedLoop,
    transitionBuilder: (context, animation, secondaryAnimation, child) {
      return _buildShadcnDialogTransitions(
        context,
        BorderRadius.zero,
        alignment ?? Alignment.center,
        animation,
        secondaryAnimation,
        child,
      );
    },
    alignment: alignment ?? Alignment.center,
  );
  return navigatorState.push(dialogRoute);
}

class _DialogOverlayWrapper<T> extends StatefulWidget {
  final DialogRoute<T> route;
  final Widget child;

  const _DialogOverlayWrapper({
    super.key,
    required this.route,
    required this.child,
  });

  @override
  State<_DialogOverlayWrapper<T>> createState() =>
      _DialogOverlayWrapperState<T>();
}

class _DialogOverlayWrapperState<T> extends State<_DialogOverlayWrapper<T>>
    with OverlayHandlerStateMixin {
  @override
  Widget build(BuildContext context) {
    return Data<OverlayHandlerStateMixin>.inherit(
      data: this,
      child: widget.child,
    );
  }

  @override
  Future<void> close([bool immediate = false]) {
    if (immediate || !widget.route.isCurrent) {
      widget.route.navigator?.removeRoute(widget.route);
    } else {
      widget.route.navigator?.pop();
    }
    return widget.route.completed;
  }

  @override
  void closeLater() {
    WidgetsBinding.instance.addPostFrameCallback((timeStamp) {
      if (widget.route.isCurrent) {
        widget.route.navigator?.pop();
      } else {
        widget.route.navigator?.removeRoute(widget.route);
      }
    });
  }

  @override
  Future<void> closeWithResult<X>([X? value]) {
    if (widget.route.isCurrent) {
      widget.route.navigator?.pop(value);
    } else {
      widget.route.navigator?.removeRoute(widget.route);
    }
    return widget.route.completed;
  }
}

class DialogOverlayHandler extends OverlayHandler {
  static bool isDialogOverlay(BuildContext context) {
    return Model.maybeOf<bool>(context, #shadcn_flutter_dialog_overlay) == true;
  }

  const DialogOverlayHandler();
  @override
  OverlayCompleter<T> show<T>({
    required BuildContext context,
    required AlignmentGeometry alignment,
    required WidgetBuilder builder,
    Offset? position,
    AlignmentGeometry? anchorAlignment,
    PopoverConstraint widthConstraint = PopoverConstraint.flexible,
    PopoverConstraint heightConstraint = PopoverConstraint.flexible,
    Key? key,
    bool rootOverlay = true,
    bool modal = true,
    bool barrierDismissable = true,
    Clip clipBehavior = Clip.none,
    Object? regionGroupId,
    Offset? offset,
    AlignmentGeometry? transitionAlignment,
    EdgeInsetsGeometry? margin,
    bool follow = true,
    bool consumeOutsideTaps = true,
    ValueChanged<PopoverAnchorState>? onTickFollow,
    bool allowInvertHorizontal = true,
    bool allowInvertVertical = true,
    bool dismissBackdropFocus = true,
    Duration? showDuration,
    Duration? dismissDuration,
    OverlayBarrier? overlayBarrier,
  }) {
    var navigatorState = Navigator.of(
      context,
      rootNavigator: rootOverlay,
    );
    final CapturedThemes themes =
        InheritedTheme.capture(from: context, to: navigatorState.context);
    final CapturedData data =
        Data.capture(from: context, to: navigatorState.context);

    // Use a consistent barrier color
    final barrierColor =
        overlayBarrier?.barrierColor ?? const Color.fromRGBO(0, 0, 0, 0.8);

    var dialogRoute = DialogRoute<T>(
      context: context,
      builder: (context) {
        final theme = Theme.of(context);
        final surfaceOpacity = theme.surfaceOpacity;
        var child = _DialogOverlayWrapper(
          route: ModalRoute.of(context) as DialogRoute<T>,
          child: builder(context),
        );
        if (overlayBarrier != null) {
          return MultiModel(
            data: const [
              Model(#shadcn_flutter_dialog_overlay, true),
            ],
            child: ModalContainer(
              modal: modal,
              surfaceClip: ModalContainer.shouldClipSurface(surfaceOpacity),
              borderRadius: overlayBarrier.borderRadius,
              padding: overlayBarrier.padding,
              barrierColor: barrierColor,
              child: child,
            ),
          );
        }
        return MultiModel(
          data: const [
            Model(#shadcn_flutter_dialog_overlay, true),
          ],
          child: child,
        );
      },
      themes: themes,
      barrierDismissible: barrierDismissable,
      barrierColor: overlayBarrier == null ? barrierColor : Colors.transparent,
      barrierLabel: 'Dismiss',
      useSafeArea: true,
      data: data,
      traversalEdgeBehavior: TraversalEdgeBehavior.closedLoop,
      transitionBuilder: (context, animation, secondaryAnimation, child) {
        return _buildShadcnDialogTransitions(
          context,
          BorderRadius.zero,
          Alignment.center,
          animation,
          secondaryAnimation,
          child,
        );
      },
      alignment: Alignment.center,
    );
    navigatorState.push(
      dialogRoute,
    );
    return DialogOverlayCompleter(dialogRoute);
  }
}

class DialogOverlayCompleter<T> extends OverlayCompleter<T> {
  final DialogRoute<T> route;

  DialogOverlayCompleter(this.route);

  @override
  Future<void> get animationFuture => route.completed;

  @override
  void dispose() {
    route.dispose();
  }

  @override
  Future<T> get future => route.popped.then((value) {
        assert(value is T, 'Dialog route was closed without returning a value');
        return value as T;
      });

  @override
  bool get isAnimationCompleted => route.animation?.isCompleted ?? true;

  @override
  bool get isCompleted => route.animation?.isCompleted ?? true;

  @override
  void remove() {
    if (route.isCurrent) {
      route.navigator?.pop();
    } else {
      route.navigator?.removeRoute(route);
    }
  }
}
