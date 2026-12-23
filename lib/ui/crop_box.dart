import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import 'images.dart';
import 'theme.dart';

/// The largest box of [shape] (width over height, in fractions of the picture)
/// that fits the picture, as near to the middle of [near] as it can be.
Rect largestCrop(double shape, Rect near) {
  final w = math.min(1.0, shape), h = math.min(1.0, 1 / shape);
  return Rect.fromLTWH(
      (near.center.dx - w / 2).clamp(0.0, 1 - w), (near.center.dy - h / 2).clamp(0.0, 1 - h), w, h);
}

/// Shows [image] with a box to drag: corners and sides resize it, and the
/// middle moves it.
class CropBox extends StatefulWidget {
  const CropBox({super.key, required this.image, required this.crop, required this.onChanged, this.shape});

  final ui.Image image;

  /// As fractions of the picture.
  final Rect crop;

  /// If set, the box keeps this width over height, also in fractions.
  final double? shape;
  final ValueChanged<Rect> onChanged;

  @override
  State<CropBox> createState() => _CropBoxState();
}

class _CropBoxState extends State<CropBox> {
  static const _reach = 32.0, _smallest = 0.04;

  // Which sides follow the finger, each -1, 0 or 1. (0, 0) moves the box.
  (int, int)? _grip;
  late Rect _from;
  late Offset _at;

  void _start(Offset p, Rect area) {
    final c = widget.crop;
    final r = Rect.fromLTWH(area.left + c.left * area.width, area.top + c.top * area.height,
        c.width * area.width, c.height * area.height);
    if (!r.inflate(_reach).contains(p)) return;
    // On a small box, leave a middle to hold it by.
    final dx = math.min(_reach, r.width / 3), dy = math.min(_reach, r.height / 3);
    int side(double v, double lo, double hi, double d) => v < lo + d ? -1 : (v > hi - d ? 1 : 0);
    var grip = (side(p.dx, r.left, r.right, dx), side(p.dy, r.top, r.bottom, dy));
    // A box with a fixed shape resizes from its corners only.
    if (widget.shape != null && (grip.$1 == 0 || grip.$2 == 0)) grip = (0, 0);
    _grip = grip;
    _from = c;
    _at = p;
  }

  void _move(Offset p, Rect area) {
    final grip = _grip;
    if (grip == null) return;
    final dx = (p.dx - _at.dx) / area.width, dy = (p.dy - _at.dy) / area.height;
    final f = _from;
    if (grip == (0, 0)) {
      return widget.onChanged(Rect.fromLTWH((f.left + dx).clamp(0.0, math.max(0.0, 1 - f.width)),
          (f.top + dy).clamp(0.0, math.max(0.0, 1 - f.height)), f.width, f.height));
    }
    final (gx, gy) = grip;
    // How far each side may go before it leaves the picture.
    final roomW = gx < 0 ? f.right : 1 - f.left, roomH = gy < 0 ? f.bottom : 1 - f.top;
    var w = (f.width + gx * dx).clamp(math.min(_smallest, roomW), roomW).toDouble();
    var h = (f.height + gy * dy).clamp(math.min(_smallest, roomH), roomH).toDouble();
    if (widget.shape case final s?) {
      w = math.min(math.max(w, h * s), math.min(roomW, roomH * s));
      h = w / s;
    }
    widget.onChanged(Rect.fromLTWH(gx < 0 ? f.right - w : f.left, gy < 0 ? f.bottom - h : f.top, w, h));
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, box) {
        final fitted = applyBoxFit(BoxFit.contain,
            Size(widget.image.width.toDouble(), widget.image.height.toDouble()), box.biggest);
        final area = Alignment.center.inscribe(fitted.destination, Offset.zero & box.biggest);
        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onPanDown: (d) => _start(d.localPosition, area),
          onPanUpdate: (d) => _move(d.localPosition, area),
          onPanEnd: (_) => _grip = null,
          child: Stack(fit: StackFit.expand, children: [
            HeldImage(widget.image, fit: BoxFit.contain),
            CustomPaint(painter: _CropPainter(widget.crop, area)),
          ]),
        );
      });
}

class _CropPainter extends CustomPainter {
  _CropPainter(this.crop, this.area);

  final Rect crop, area;

  @override
  void paint(Canvas canvas, Size size) {
    final r = Rect.fromLTWH(area.left + crop.left * area.width, area.top + crop.top * area.height,
        crop.width * area.width, crop.height * area.height);
    canvas.drawPath(
        Path()
          ..fillType = PathFillType.evenOdd
          ..addRect(area)
          ..addRect(r),
        Paint()..color = const Color(0xB0000000));
    final thin = Paint()..color = const Color(0x66FFFFFF);
    for (final t in const [1 / 3, 2 / 3]) {
      canvas.drawLine(Offset(r.left + r.width * t, r.top), Offset(r.left + r.width * t, r.bottom), thin);
      canvas.drawLine(Offset(r.left, r.top + r.height * t), Offset(r.right, r.top + r.height * t), thin);
    }
    final line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..color = accent;
    canvas.drawRect(r, line);
    for (final p in [r.topLeft, r.topRight, r.bottomLeft, r.bottomRight]) {
      canvas.drawCircle(p, 8, Paint()..color = accent);
    }
  }

  @override
  bool shouldRepaint(_CropPainter old) => old.crop != crop || old.area != area;
}
