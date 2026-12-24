import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/gestures.dart';
import 'package:flutter/physics.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../engine/filter.dart';
import '../session.dart';
import 'images.dart';
import 'previews.dart';
import 'theme.dart';

/// Filters one at a time, large, in a row that loops around. The middle one is
/// redrawn sharply once it comes to rest.
class FilterCarousel extends StatefulWidget {
  const FilterCarousel({
    super.key,
    required this.session,
    required this.items,
    required this.small,
    required this.sharp,
    required this.onAdd,
    required this.onAdjust,
    required this.onFullScreen,
  });

  final Session session;
  final List<PreviewItem<FilterSpec>> items;

  /// The picture so far, and the picture before any filter.
  final ({ui.Image base, ui.Image original}) small;
  final ({ui.Image base, ui.Image original})? sharp;
  final ValueChanged<FilterSpec> onAdd, onAdjust, onFullScreen;

  @override
  State<FilterCarousel> createState() => _FilterCarouselState();
}

class _FilterCarouselState extends State<FilterCarousel> {
  // Nobody swipes this far back, so the row seems to have no start.
  static const _laps = 1000;

  late int _page = widget.items.length * _laps;
  PageController? _controller;
  Timer? _rest;
  bool _resting = true, _before = false;
  final _focus = FocusNode();

  PreviewItem<FilterSpec> _item(int page) => widget.items[page % widget.items.length];

  @override
  void initState() {
    super.initState();
    _focus.requestFocus();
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
            const SingleActivator(LogicalKeyboardKey.enter): () => widget.onAdd(now.value),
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
                    physics: _FlingPhysics(fraction),
                    onPageChanged: _arrived,
                    itemBuilder: (context, i) => _tile(controller, i),
                  ),
                ),
                if (box.maxWidth >= 600) ...[
                  Align(alignment: Alignment.centerLeft, child: _arrow(Icons.chevron_left, 'Previous filter', -1)),
                  Align(alignment: Alignment.centerRight, child: _arrow(Icons.chevron_right, 'Next filter', 1)),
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
          Text('${now.value.category}, ${_page % widget.items.length + 1} of ${widget.items.length}',
              style: const TextStyle(fontSize: 13, color: inkSoft)),
        ]),
      ),
      Padding(
        padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
        child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          FilledButton.tonalIcon(
              onPressed: () => widget.onAdjust(now.value),
              icon: const Icon(Icons.tune, size: 20),
              label: const Text('Adjust')),
          const SizedBox(width: 8),
          FilledButton.icon(
              onPressed: () => widget.onAdd(now.value), icon: const Icon(Icons.add, size: 20), label: const Text('Add')),
        ]),
      ),
    ]);
  }

  Widget _arrow(IconData icon, String tip, int by) => Padding(
        padding: const EdgeInsets.all(12),
        child: IconButton.filledTonal(onPressed: () => _step(by), icon: Icon(icon), tooltip: tip),
      );

  Widget _tile(PageController controller, int i) {
    final item = _item(i), isNow = i == _page;
    Widget draw(({ui.Image base, ui.Image original}) p, {required bool queued}) => GenomeImage(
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
                  child: Stack(fit: StackFit.expand, children: [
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
class _FlingPhysics extends ScrollPhysics {
  const _FlingPhysics(this.fraction, {super.parent});

  final double fraction;

  @override
  _FlingPhysics applyTo(ScrollPhysics? ancestor) => _FlingPhysics(fraction, parent: buildParent(ancestor));

  @override
  Simulation? createBallisticSimulation(ScrollMetrics position, double velocity) {
    final extent = position.viewportDimension * fraction;
    if (extent <= 0) return null;
    final tolerance = toleranceFor(position);
    final here = position.pixels / extent;
    var page = here.roundToDouble();
    if (velocity.abs() > tolerance.velocity) {
      final glide = (FrictionSimulation(0.08, position.pixels, velocity).finalX / extent).roundToDouble();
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
