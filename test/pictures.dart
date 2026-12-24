import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';

const red = 0xFFFF0000, green = 0xFF00FF00, blue = 0xFF0000FF, white = 0xFFFFFFFF, black = 0xFF000000;

/// 80 by 40: red, green over blue, white.
ui.Image corners() {
  final rec = ui.PictureRecorder();
  final c = ui.Canvas(rec);
  for (final (x, y, color) in [(0.0, 0.0, red), (40.0, 0.0, green), (0.0, 20.0, blue), (40.0, 20.0, white)]) {
    c.drawRect(Rect.fromLTWH(x, y, 40, 20), Paint()..color = Color(color));
  }
  return rec.endRecording().toImageSync(80, 40);
}
