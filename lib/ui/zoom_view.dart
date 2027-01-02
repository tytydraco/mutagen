import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';

import '../engine/genome.dart';
import '../session.dart';
import 'color_field.dart';
import 'images.dart';
import 'settings_page.dart';
import 'theme.dart';

/// Pinch to zoom, then drag to look around. Works inside a scrolling page: two
/// fingers always zoom, and one finger scrolls the page until zoomed in.
class ZoomView extends StatefulWidget {
  const ZoomView({super.key, required this.child, this.onTap, this.wheel = false});

  final Widget child;
  final VoidCallback? onTap;

  /// Whether a mouse wheel zooms. Leave off where it should scroll the page.
  final bool wheel;

  @override
  State<ZoomView> createState() => _ZoomViewState();
}

class _ZoomViewState extends State<ZoomView> {
  static const _most = 12.0;

  double _scale = 1;
  Offset _offset = Offset.zero;
  Size _size = Size.zero;

  // Where the fingers came down, on the picture itself.
  double _startScale = 1;
  Offset _held = Offset.zero;

  void _hold(Offset at) {
    _startScale = _scale;
    _held = (at - _offset) / _scale;
  }

  void _zoomTo(double scale, Offset at) => setState(() {
        _scale = scale.clamp(1.0, _most);
        final o = at - _held * _scale;
        _offset = Offset(o.dx.clamp(_size.width * (1 - _scale), 0), o.dy.clamp(_size.height * (1 - _scale), 0));
      });

  void _reset() => setState(() {
        _scale = 1;
        _offset = Offset.zero;
      });

  void _signal(PointerSignalEvent e) {
    final factor = switch (e) {
      PointerScaleEvent() => e.scale,
      PointerScrollEvent() when widget.wheel => e.scrollDelta.dy > 0 ? 1 / 1.15 : 1.15,
      _ => null,
    };
    if (factor == null) return;
    GestureBinding.instance.pointerSignalResolver.register(e, (_) {
      _hold(e.localPosition);
      _zoomTo(_scale * factor, e.localPosition);
    });
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, box) {
        _size = box.biggest;
        return Listener(
          onPointerSignal: _signal,
          child: RawGestureDetector(
            behavior: HitTestBehavior.opaque,
            gestures: {
              TapGestureRecognizer: GestureRecognizerFactoryWithHandlers<TapGestureRecognizer>(
                  TapGestureRecognizer.new, (r) => r.onTap = widget.onTap),
              _ZoomRecognizer: GestureRecognizerFactoryWithHandlers<_ZoomRecognizer>(
                _ZoomRecognizer.new,
                (r) => r
                  // Once zoomed in, a short drag must win over the page's own.
                  ..gestureSettings = _scale > 1
                      ? const DeviceGestureSettings(touchSlop: 4)
                      : MediaQuery.maybeGestureSettingsOf(context)
                  ..onStart = ((d) => _hold(d.localFocalPoint))
                  ..onUpdate = ((d) => _zoomTo(_startScale * d.scale, d.localFocalPoint))
                  ..onEnd = (_) {
                    if (_scale < 1.05) _reset();
                  },
              ),
            },
            child: Stack(fit: StackFit.expand, children: [
              ClipRect(
                child: Transform(
                  transform: Matrix4.identity()
                    ..translateByDouble(_offset.dx, _offset.dy, 0, 1)
                    ..scaleByDouble(_scale, _scale, 1, 1),
                  child: widget.child,
                ),
              ),
              if (_scale > 1)
                Positioned(
                  top: 8,
                  left: 0,
                  right: 0,
                  child: Center(
                    child: ActionChip(
                      onPressed: _reset,
                      avatar: const Icon(Icons.zoom_out_map, size: 18),
                      label: Text('${(_scale * 100).round()}%, show all'),
                    ),
                  ),
                ),
            ]),
          ),
        );
      });
}

/// Claims a second finger at once, before a page around it can start to scroll.
class _ZoomRecognizer extends ScaleGestureRecognizer {
  @override
  void addAllowedPointer(PointerDownEvent event) {
    super.addAllowedPointer(event);
    if (pointerCount >= 2) resolve(GestureDisposition.accepted);
  }
}

/// The picture with [genome] on it: pinch to zoom, tap to see it full screen,
/// and hold the corner button to see it without filters.
class PictureView extends StatefulWidget {
  const PictureView({super.key, required this.session, required this.genome, this.wheel = true, this.onTap});

  final Session session;
  final Genome genome;
  final bool wheel;

  /// Replaces going full screen.
  final VoidCallback? onTap;

  @override
  State<PictureView> createState() => _PictureViewState();
}

class _PictureViewState extends State<PictureView> {
  bool _before = false;

  void _hold(bool v) => setState(() => _before = v);

  @override
  Widget build(BuildContext context) {
    final s = widget.session;
    return Stack(fit: StackFit.expand, children: [
      Semantics(
        button: true,
        label: widget.onTap == null ? 'Picture. Tap for full screen' : 'Picture. Tap to go back',
        child: ZoomView(
          wheel: widget.wheel,
          onTap: widget.onTap ?? () => showFullScreen(context, s, widget.genome),
          child: Stack(fit: StackFit.expand, children: [
            Center(
              child: AspectRatio(
                aspectRatio: s.aspect,
                child: const CustomPaint(
                    painter: CheckerPainter(light: Color(0xFF2B2B2B), dark: Color(0xFF1F1F1F), square: 10)),
              ),
            ),
            GenomeImage(
              renderer: s.renderer,
              genome: widget.genome,
              base: s.work,
              draft: widget.genome.needsFullSize ? s.thumb : null,
              full: widget.genome.needsFullSize && s.full.width != s.work.width ? s.full : null,
              fit: BoxFit.contain,
            ),
            if (_before) HeldImage(s.work, fit: BoxFit.contain),
            GuideLines(guides: s.guides, aspect: s.aspect),
          ]),
        ),
      ),
      if (_before) const Align(alignment: Alignment.topCenter, child: Chip(label: Text('Without filters'))),
      if (widget.genome.active.isNotEmpty)
        Positioned(
          right: 12,
          bottom: 8,
          child: Tooltip(
            message: 'Hold to see it without filters',
            triggerMode: TooltipTriggerMode.manual,
            child: GestureDetector(
              onTapDown: (_) => _hold(true),
              onTapUp: (_) => _hold(false),
              onTapCancel: () => _hold(false),
              child: const SizedBox.square(
                dimension: 48,
                child: DecoratedBox(
                  decoration: BoxDecoration(color: Color(0xCC212121), shape: BoxShape.circle),
                  child: Icon(Icons.compare, semanticLabel: 'Hold to see it without filters'),
                ),
              ),
            ),
          ),
        ),
    ]);
  }
}

/// Shows the picture alone. Tap it again to go back.
void showFullScreen(BuildContext context, Session session, Genome genome) => Navigator.push(
      context,
      PageRouteBuilder<void>(
        transitionDuration: const Duration(milliseconds: 180),
        reverseTransitionDuration: const Duration(milliseconds: 150),
        transitionsBuilder: (_, animation, _, child) => FadeTransition(opacity: animation, child: child),
        pageBuilder: (context, _, _) => Material(
          color: Colors.black,
          child: SafeArea(
            child: Stack(children: [
              Positioned.fill(
                child: PictureView(session: session, genome: genome, onTap: () => Navigator.pop(context)),
              ),
              Positioned(
                top: 8,
                right: 8,
                child: IconButton(
                  onPressed: () => Navigator.pop(context),
                  style: IconButton.styleFrom(backgroundColor: const Color(0xCC212121), foregroundColor: ink),
                  icon: const Icon(Icons.close),
                  tooltip: 'Close',
                ),
              ),
            ]),
          ),
        ),
      ),
    );
