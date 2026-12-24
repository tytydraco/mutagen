import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:mutagen/engine/renderer.dart';

/// A tiny summary of a picture, to spot blank results and to tell two apart.
class Fingerprint {
  Fingerprint._(this._average, this._points);

  /// 16x16 averaged RGB: what the picture looks like from across the room.
  final List<double> _average;

  /// 16x16 single pixels: averaging would turn fine lines into flat grey.
  final List<double> _points;

  static Future<Fingerprint> of(ui.Image img) async {
    final rec = ui.PictureRecorder();
    final c = ui.Canvas(rec);
    final from = ui.Rect.fromLTWH(0, 0, img.width.toDouble(), img.height.toDouble());
    final avg = Renderer.resize(img, 16, 16);
    c.drawImage(avg, ui.Offset.zero, ui.Paint());
    c.drawImageRect(img, from, const ui.Rect.fromLTWH(16, 0, 16, 16), ui.Paint());
    final small = rec.endRecording().toImageSync(32, 16);
    avg.dispose();
    final d = (await small.toByteData())!;
    small.dispose();
    List<double> half(int x0) => [
          for (var y = 0; y < 16; y++)
            for (var x = x0; x < x0 + 16; x++)
              for (var ch = 0; ch < 3; ch++) d.getUint8((y * 32 + x) * 4 + ch) / 255,
        ];
    return Fingerprint._(half(0), half(16));
  }

  double distance(Fingerprint o) {
    var s = 0.0;
    for (var i = 0; i < _average.length; i++) {
      s += (_average[i] - o._average[i]).abs();
    }
    return s / _average.length;
  }

  /// How much the picture varies from place to place, per channel.
  double get detail {
    var total = 0.0;
    for (var ch = 0; ch < 3; ch++) {
      final x = [for (var i = ch; i < _points.length; i += 3) _points[i]];
      final m = x.reduce((a, b) => a + b) / x.length;
      total += x.map((e) => (e - m) * (e - m)).reduce((a, b) => a + b) / x.length;
    }
    return math.sqrt(total / 3);
  }

  bool get isNearlyBlank => detail < 0.05;
}
