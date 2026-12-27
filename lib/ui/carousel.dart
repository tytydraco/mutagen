import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/physics.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../session.dart';
import 'gallery.dart';
import 'images.dart';
import 'theme.dart';

/// Previews one at a time, large, in a row that loops around. The middle one is
/// redrawn sharply once it comes to rest.
class Carousel<T> extends StatefulWidget {
  const Carousel({
    super.key,
    required this.session,
    required this.items,
    required this.small,
    required this.sharp,
    required this.actions,
    required this.onEnter,
    required this.onFullScreen,
    this.isSelected,
    this.takesFocus = true,
  });

  final Session session;
  final List<PreviewItem<T>> items;

  /// What the previews are drawn over, quickly and then in detail.
  final Pictures small;
  final Pictures? sharp;

  /// The buttons below the middle preview.
  final List<Widget> Function(T) actions;
  final ValueChanged<T> onEnter, onFullScreen;

  /// The one in use, which is where the row starts.
  final bool Function(T)? isSelected;

  /// Whether the arrow keys work right away.
  final bool takesFocus;

  @override
  State<Carousel<T>> createState() => _CarouselState<T>();
}

class _CarouselState<T> extends State<Carousel<T>> {
  // Nobody swipes this far back, so the row seems to have no start.
  static const _laps = 1000;

  late int _page = widget.items.length * _laps + math.max(0, widget.items.indexWhere((i) => _isSelected(i.value)));
  PageController? _controller;
  Timer? _rest;
  bool _resting = true, _before = false;
  final _focus = FocusNode();

  PreviewItem<T> _item(int page) => widget.items[page % widget.items.length];

  bool _isSelected(T value) => widget.isSelected?.call(value) ?? false;

  @override
  void initState() {
    super.initState();
    if (widget.takesFocus) _focus.requestFocus();
  }

  @override
  void dispose() {
    _rest?.cancel();
    _controller?.dispose();
    _focus.dispose();
    super.dispose();
  }

  /// A controller whose pages take up [fraction] of the width.
  PageController _controllerFor(double fraction) {
    final old = _controller;
    if (old != null && (old.viewportFraction - fraction).abs() < 0.01) return old;
    if (old != null) WidgetsBinding.instance.addPostFrameCallback((_) => old.dispose());
    return _controller = PageController(initialPage: _page, viewportFraction: fraction);
  }

  void _step(int by) => _controller?.animateToPage(_page + by,
      duration: const Duration(milliseconds: 250), curve: Curves.easeOutCubic);

  void _arrived(int page) {
    _rest?.cancel();
    setState(() {
      _page = page;
      _resting = false;
    });
    _rest = Timer(const Duration(milliseconds: 220), () => setState(() => _resting = true));
  }

  @override
  Widget build(BuildContext context) {
    final now = _item(_page);
    return Column(children: [
      Expanded(
        child: CallbackShortcuts(
          bindings: {
            const SingleActivator(LogicalKeyboardKey.arrowLeft): () => _step(-1),
            const SingleActivator(LogicalKeyboardKey.arrowRight): () => _step(1),
            const SingleActivator(LogicalKeyboardKey.enter): () => widget.onEnter(now.value),
          },
          child: Focus(
            focusNode: _focus,
            child: LayoutBuilder(builder: (context, box) {
              // As wide as the picture is, so that its neighbors show beside it.
              final picture = box.maxHeight * widget.session.aspect + 24;
              final fraction = (picture / box.maxWidth).clamp(0.2, 0.76);
              final controller = _controllerFor(fraction);
              return Stack(alignment: Alignment.center, children: [
                ScrollConfiguration(
                  // Let a mouse drag the row as well.
                  behavior: ScrollConfiguration.of(context)
                      .copyWith(dragDevices: PointerDeviceKind.values.toSet(), scrollbars: false),
                  child: PageView.builder(
                    key: ValueKey(controller),
                    controller: controller,
                    pageSnapping: false,
                    physics: FlingPhysics(fraction),
                    onPageChanged: _arrived,
                    itemBuilder: (context, i) => _tile(controller, i),
                  ),
                ),
                if (box.maxWidth >= 600) ...[
                  Align(alignment: Alignment.centerLeft, child: _arrow(Icons.chevron_left, 'Previous', -1)),
                  Align(alignment: Alignment.centerRight, child: _arrow(Icons.chevron_right, 'Next', 1)),
                ],
              ]);
            }),
          ),
        ),
      ),
      const SizedBox(height: 10),
      Semantics(
        liveRegion: true,
        child: Column(children: [
          Text(now.label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
          Text(
              [
                ?now.group,
                '${_page % widget.items.length + 1} of ${widget.items.length}',
                if (_isSelected(now.value)) 'in use',
              ].join(', '),
              style: const TextStyle(fontSize: 13, color: inkSoft)),
        ]),
      ),
      Padding(
        padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
        child: Row(mainAxisAlignment: MainAxisAlignment.center, spacing: 8, children: widget.actions(now.value)),
      ),
    ]);
  }

  Widget _arrow(IconData icon, String tip, int by) => Padding(
        padding: const EdgeInsets.all(12),
        child: IconButton.filledTonal(onPressed: () => _step(by), icon: Icon(icon), tooltip: tip),
      );

  Widget _tile(PageController controller, int i) {
    final item = _item(i), isNow = i == _page;
    Widget draw(Pictures p, {required bool queued}) => GenomeImage(
        renderer: widget.session.renderer,
        genome: item.genome,
        base: p.base,
        original: p.original,
        fit: BoxFit.contain,
        queued: queued);
    return AnimatedBuilder(
      animation: controller,
      builder: (context, child) {
        final at = controller.position.haveDimensions ? controller.page! : _page.toDouble();
        final away = (i - at).abs().clamp(0.0, 1.0);
        return Opacity(opacity: 1 - 0.45 * away, child: Transform.scale(scale: 1 - 0.14 * away, child: child));
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6),
        child: Semantics(
          image: true,
          label: item.label,
          child: GestureDetector(
            onTap: () => isNow ? widget.onFullScreen(item.value) : _step(i - _page),
            onLongPressStart: isNow ? (_) => setState(() => _before = true) : null,
            onLongPressEnd: isNow ? (_) => setState(() => _before = false) : null,
            child: Center(
              child: AspectRatio(
                aspectRatio: widget.session.aspect,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: item.icon != null
                      ? ColoredBox(color: raised, child: Icon(item.icon, size: 72, color: accent))
                      : Stack(fit: StackFit.expand, children: [
                    draw(widget.small, queued: true),
                    if (isNow && _resting && widget.sharp != null) draw(widget.sharp!, queued: false),
                    if (isNow && _before) HeldImage((widget.sharp ?? widget.small).base, fit: BoxFit.contain),
                  ]),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Glides past several pages on a hard swipe, and always stops on one.
class FlingPhysics extends ScrollPhysics {
  const FlingPhysics(this.fraction, {this.drag = 0.08, super.parent});

  final double fraction;

  /// How much of the speed is left after a second. Less stops sooner.
  final double drag;

  @override
  FlingPhysics applyTo(ScrollPhysics? ancestor) => FlingPhysics(fraction, drag: drag, parent: buildParent(ancestor));

  @override
  Simulation? createBallisticSimulation(ScrollMetrics position, double velocity) {
    final extent = position.viewportDimension * fraction;
    if (extent <= 0) return null;
    final tolerance = toleranceFor(position);
    final here = position.pixels / extent;
    var page = here.roundToDouble();
    if (velocity.abs() > tolerance.velocity) {
      final glide = (FrictionSimulation(drag, position.pixels, velocity).finalX / extent).roundToDouble();
      // Even a small flick moves on by one.
      page = velocity > 0 ? math.max(glide, here.ceilToDouble()) : math.min(glide, here.floorToDouble());
    }
    final target = page * extent;
    if ((target - position.pixels).abs() < tolerance.distance && velocity.abs() < tolerance.velocity) return null;
    return ScrollSpringSimulation(spring, position.pixels, target, velocity, tolerance: tolerance);
  }

  @override
  bool get allowImplicitScrolling => false;
}
