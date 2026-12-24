import 'dart:math' as math;
import 'dart:ui' as ui;

/// A painted lake at sunset, so there is something to work on on first launch.
Future<ui.Image> paintSample(int w, int h) async {
  final rec = ui.PictureRecorder();
  final c = ui.Canvas(rec);
  final rng = math.Random(11);
  final W = w.toDouble(), H = h.toDouble(), shore = H * 0.62;
  ui.Color rgb(int v) => ui.Color(0xFF000000 | v);
  ui.Paint fill(ui.Offset a, ui.Offset b, List<int> cols, List<double> stops) =>
      ui.Paint()..shader = ui.Gradient.linear(a, b, cols.map(rgb).toList(), stops);

  c.drawRect(ui.Rect.fromLTWH(0, 0, W, H), fill(ui.Offset.zero, ui.Offset(0, shore),
      [0x1D2B64, 0x7A3B8F, 0xE8607A, 0xFFB56B, 0xFFE3A3], [0, .35, .62, .85, 1]));
  for (var i = 0; i < 90; i++) {
    c.drawCircle(ui.Offset(rng.nextDouble() * W, rng.nextDouble() * H * .25),
        W * (.0006 + rng.nextDouble() * .0016), ui.Paint()..color = rgb(0xFFF6E0).withValues(alpha: rng.nextDouble()));
  }
  // Clouds: soft clumps, lit from below.
  for (var k = 0; k < 9; k++) {
    final x = rng.nextDouble() * W, y = H * (.14 + rng.nextDouble() * .28), s = W * (.05 + rng.nextDouble() * .08);
    for (var i = 0; i < 16; i++) {
      final o = ui.Offset(x + (rng.nextDouble() - .5) * s * 4.5, y + (rng.nextDouble() - .5) * s * .6);
      c.drawOval(ui.Rect.fromCenter(center: o, width: s * 1.6, height: s * .5), ui.Paint()
        ..color = rgb(i.isEven ? 0xFFC7A8 : 0xB4567F).withValues(alpha: .22)
        ..maskFilter = ui.MaskFilter.blur(ui.BlurStyle.normal, s * .16));
    }
  }
  final sun = ui.Offset(W * .64, H * .47);
  c.drawCircle(sun, W * .42, ui.Paint()..shader = ui.Gradient.radial(sun, W * .42,
      [rgb(0xFFE9A8).withValues(alpha: .75), rgb(0xFFB060).withValues(alpha: 0)]));
  c.drawCircle(sun, W * .085, ui.Paint()..color = rgb(0xFFF7D6));

  void ridge(double y, double amp, double rough, int top, int bottom) {
    final path = ui.Path()..moveTo(0, H);
    final a = [for (var i = 0; i < 6; i++) rng.nextDouble() * 6.28];
    for (var x = 0.0; x <= W; x += W / 300) {
      var n = 0.0;
      for (var i = 0; i < 6; i++) {
        final f = math.pow(2, i).toDouble();
        n += (1 - math.sin(x / W * 3.2 * f + a[i]).abs() * 2) * math.pow(rough, i);
      }
      path.lineTo(x, H * y - n * H * amp);
    }
    path..lineTo(W, H)..close();
    c.drawPath(path, fill(ui.Offset(0, H * (y - amp * 1.6)), ui.Offset(0, shore), [top, bottom], [0, 1]));
  }

  ridge(.52, .055, .5, 0x8A4C8C, 0xF09A86);
  ridge(.565, .05, .48, 0x553573, 0xB95F83);
  ridge(.605, .03, .5, 0x2B2454, 0x6B3B6E);

  c.drawRect(ui.Rect.fromLTRB(0, shore, W, H), fill(ui.Offset(0, shore), ui.Offset(0, H),
      [0xFFC37D, 0xD9667F, 0x5B3A7E, 0x182250], [0, .22, .6, 1]));
  for (var i = 0; i < 520; i++) {
    final t = math.pow(rng.nextDouble(), 1.4).toDouble(), y = shore + (H - shore) * t;
    final near = rng.nextDouble() < .5;
    final x = near ? sun.dx + (rng.nextDouble() - .5) * W * (.12 + t * .4) : rng.nextDouble() * W;
    c.drawOval(ui.Rect.fromCenter(center: ui.Offset(x, y), width: W * (.012 + t * .09), height: H * (.0008 + t * .0035)),
        ui.Paint()..color = rgb(near ? 0xFFF0BE : (i.isEven ? 0x2A2E68 : 0xFF9E8A)).withValues(alpha: near ? .65 : .3));
  }
  // Pines on both banks.
  void pine(double x, double base, double s) {
    final p = ui.Paint()..color = rgb(0x0E1430);
    c.drawRect(ui.Rect.fromLTWH(x - s * .02, base - s, s * .04, s), p);
    for (var i = 0; i < 9; i++) {
      final t = i / 9, y = base - s + s * t * .92, hw = s * (.03 + t * .2);
      c.drawPath(ui.Path()..moveTo(x, y - s * .04)..lineTo(x + hw, y + s * .13)..lineTo(x - hw, y + s * .13)..close(), p);
    }
  }

  for (final (x, s) in [(.03, .42), (.1, .55), (.17, .36), (.23, .25), (.9, .33), (.97, .48), (.84, .2)]) {
    pine(W * x, H * (1.0 - (x - .5).abs() * .1), H * s);
  }
  // A red canoe and some birds.
  final bx = W * .5, by = H * .8, bw = W * .13;
  c.drawOval(ui.Rect.fromCenter(center: ui.Offset(bx, by + bw * .16), width: bw * 2.1, height: bw * .16),
      ui.Paint()..color = rgb(0x1B1840).withValues(alpha: .55));
  c.drawPath(ui.Path()
    ..moveTo(bx - bw, by - bw * .16)
    ..quadraticBezierTo(bx, by + bw * .1, bx + bw, by - bw * .16)
    ..quadraticBezierTo(bx + bw * .7, by + bw * .22, bx, by + bw * .22)
    ..quadraticBezierTo(bx - bw * .7, by + bw * .22, bx - bw, by - bw * .16), ui.Paint()..color = rgb(0xD5322E));
  for (var i = 0; i < 7; i++) {
    final x = W * (.22 + i * .035), y = H * (.24 + (i - 3).abs() * .013), s = W * .012;
    c.drawPath(ui.Path()..moveTo(x - s, y - s * .5)..quadraticBezierTo(x - s * .4, y - s * .7, x, y)
      ..quadraticBezierTo(x + s * .4, y - s * .7, x + s, y - s * .5),
        ui.Paint()..color = rgb(0x1D1A3C)..style = ui.PaintingStyle.stroke..strokeWidth = W * .0022);
  }
  final pic = rec.endRecording();
  final img = await pic.toImage(w, h);
  pic.dispose();
  return img;
}
