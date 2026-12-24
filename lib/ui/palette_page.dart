import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../engine/filter.dart';
import '../engine/genome.dart';
import '../session.dart';
import 'color_picker.dart';
import 'controls.dart';
import 'theme.dart';
import 'zoom_view.dart';

/// Makes a palette, with the picture drawn in it all along. Pops with the
/// colors, or null if nothing should change.
class PalettePage extends StatefulWidget {
  const PalettePage({super.key, required this.session, required this.colors, required this.draw});

  final Session session;
  final List<ColorStop> colors;

  /// The filters, given the colors.
  final Genome Function(List<ColorStop>) draw;

  @override
  State<PalettePage> createState() => _PalettePageState();
}

class _PalettePageState extends State<PalettePage> {
  late List<ColorStop> _stops = widget.colors;
  late Genome _genome = widget.draw(_stops);
  int _now = 0;

  // Changes when the picker should show another color than the one it set.
  int _picker = 0;

  void _set(List<ColorStop> stops, {int? now}) => setState(() {
        _stops = stops;
        _genome = widget.draw(stops);
        if (now != null) _select(now);
      });

  void _select(int i) {
    _now = i;
    _picker++;
  }

  /// Moves the current color, but never past its neighbors.
  void _move(double at) {
    final lo = _now == 0 ? 0.0 : _stops[_now - 1].$1;
    final hi = _now == _stops.length - 1 ? 1.0 : _stops[_now + 1].$1;
    _set([..._stops]..[_now] = (at.clamp(lo, hi), _stops[_now].$2));
  }

  /// Adds a color halfway to the next one, or to the one before the last.
  void _add() {
    final i = _now == _stops.length - 1 ? _now : _now + 1;
    final (a, ca) = _stops[i - 1];
    final (b, cb) = _stops[i];
    _set([..._stops]..insert(i, ((a + b) / 2, Color.lerp(Color(ca), Color(cb), 0.5)!.toARGB32())), now: i);
  }

  void _remove() => _set([..._stops]..removeAt(_now), now: math.min(_now, _stops.length - 2));

  void _reverse() => _set([for (final (at, c) in _stops.reversed) (1 - at, c)], now: _stops.length - 1 - _now);

  void _space() => _set([for (final (i, s) in _stops.indexed) (i / (_stops.length - 1), s.$2)]);

  @override
  Widget build(BuildContext context) {
    final (at, color) = _stops[_now];
    final picture = PictureView(session: widget.session, genome: _genome);
    final controls = Material(
      color: panel,
      child: Column(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
          child: PaletteBar(
            stops: _stops,
            selected: _now,
            onSelect: (i) => setState(() => _select(i)),
            onMove: _move,
          ),
        ),
        Expanded(
          child: ListView(padding: const EdgeInsets.only(bottom: 24), children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: Wrap(children: [
                for (final (icon, label, act) in [
                  (Icons.add, 'Add', _stops.length < maxStops ? _add : null),
                  (Icons.delete_outline, 'Remove', _stops.length > minStops ? _remove : null),
                  (Icons.swap_horiz, 'Reverse', _reverse),
                  (Icons.horizontal_distribute, 'Even out', _space),
                ])
                  TextButton.icon(
                      onPressed: act,
                      style: TextButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 8)),
                      icon: Icon(icon),
                      label: Text(label)),
              ]),
            ),
            ColorPicker(
              key: ValueKey(_picker),
              color: color,
              onChanged: (c) => _set([..._stops]..[_now] = (_stops[_now].$1, c)),
            ),
            LabeledSlider(
                label: 'Position',
                valueText: '${(at * 100).round()}%',
                value: at,
                onStart: () {},
                onChanged: _move),
          ]),
        ),
      ]),
    );
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
            onPressed: () => Navigator.pop(context), icon: const Icon(Icons.close), tooltip: 'Cancel'),
        titleSpacing: 0,
        title: const Text('Custom palette', overflow: TextOverflow.ellipsis),
        actions: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: FilledButton(onPressed: () => Navigator.pop(context, _stops), child: const Text('Done')),
          ),
        ],
      ),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, box) => box.maxWidth >= 800
              ? Row(children: [
                  Expanded(child: Padding(padding: const EdgeInsets.all(16), child: picture)),
                  SizedBox(width: 400, child: controls),
                ])
              : Column(children: [
                  SizedBox(height: box.maxHeight * 0.36, width: double.infinity, child: picture),
                  Expanded(child: controls),
                ]),
        ),
      ),
    );
  }
}

/// A palette from its start to its end. With [onMove], its colors have grips:
/// tap one to select it, and drag it along.
class PaletteBar extends StatelessWidget {
  const PaletteBar({super.key, required this.stops, this.selected, this.onSelect, this.onMove});

  final List<ColorStop> stops;
  final int? selected;
  final ValueChanged<int>? onSelect;
  final ValueChanged<double>? onMove;

  // Room for half a grip at both ends.
  static const _edge = 16.0;

  @override
  Widget build(BuildContext context) {
    if (onMove == null) {
      return SizedBox(height: 28, child: CustomPaint(painter: _BarPainter(stops, null, 0), size: Size.infinite));
    }
    return SizedBox(
      height: 52,
      child: LayoutBuilder(builder: (context, box) {
        final width = box.maxWidth - 2 * _edge;
        double at(Offset p) => ((p.dx - _edge) / width).clamp(0.0, 1.0);
        void select(Offset p) {
          final x = at(p);
          var best = selected ?? 0;
          for (var i = 0; i < stops.length; i++) {
            final d = (stops[i].$1 - x).abs() - (stops[best].$1 - x).abs();
            // Of two in one place, take the one that can move toward the touch.
            if (d < 0 || (d == 0 && i > best && x > stops[i].$1)) best = i;
          }
          if (best != selected) onSelect!(best);
        }

        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: (d) => select(d.localPosition),
          onHorizontalDragStart: (d) => select(d.localPosition),
          onHorizontalDragUpdate: (d) => onMove!(at(d.localPosition)),
          child: Semantics(
            label: 'Palette',
            value: 'Color ${(selected ?? 0) + 1} of ${stops.length}',
            increasedValue: 'Next color',
            decreasedValue: 'Previous color',
            onIncrease: () => onSelect!(math.min((selected ?? 0) + 1, stops.length - 1)),
            onDecrease: () => onSelect!(math.max((selected ?? 0) - 1, 0)),
            child: CustomPaint(painter: _BarPainter(stops, selected, _edge), size: Size.infinite),
          ),
        );
      }),
    );
  }
}

class _BarPainter extends CustomPainter {
  _BarPainter(this.stops, this.selected, this.edge);

  final List<ColorStop> stops;
  final int? selected;
  final double edge;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = edge == 0 ? Offset.zero & size : Rect.fromLTRB(0, 10, size.width, size.height - 10);
    final paint = Paint()
      ..shader = LinearGradient(
        colors: [for (final s in stops) Color(s.$2)],
        stops: [for (final s in stops) s.$1],
      ).createShader(Rect.fromLTRB(edge, 0, size.width - edge, size.height));
    canvas.drawRRect(RRect.fromRectAndRadius(rect, const Radius.circular(8)), paint);
    if (edge == 0) return;
    void grip(int i, double r, Color ring) => drawHandle(
        canvas,
        Offset(edge + stops[i].$1 * (size.width - 2 * edge), size.height / 2),
        r,
        Color(stops[i].$2),
        ring: ring);
    for (var i = 0; i < stops.length; i++) {
      if (i != selected) grip(i, 12, Colors.white);
    }
    if (selected case final i?) grip(i, 17, accent);
  }

  @override
  bool shouldRepaint(_BarPainter old) => old.stops != stops || old.selected != selected;
}
