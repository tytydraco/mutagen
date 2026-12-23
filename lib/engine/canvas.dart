import 'dart:math' as math;
import 'dart:ui' as ui;

/// What happens when the crop and the canvas have different proportions.
enum CanvasFit {
  cover('Fill', 'Cuts off what sticks out'),
  contain('Fit', 'Shows everything, with background around it'),
  stretch('Stretch', 'Squashes the picture to match');

  const CanvasFit(this.label, this.help);
  final String label, help;
}

/// The biggest canvas: more than this and phones run out of graphics memory.
const maxCanvasSide = 8192, maxCanvasPixels = 24000000;

/// How the opened photo is laid on the canvas, before any filter.
///
/// The photo itself is never changed, so every edit can be taken back later
/// without losing quality.
class CanvasSpec {
  const CanvasSpec({
    required this.width,
    required this.height,
    this.turns = 0,
    this.flipX = false,
    this.flipY = false,
    this.angle = 0,
    this.crop = const ui.Rect.fromLTWH(0, 0, 1, 1),
    this.fit = CanvasFit.cover,
    this.margin = 0,
    this.background = 0xFFFFFFFF,
  });

  /// The whole of [photo] at its own size.
  CanvasSpec.of(ui.Image photo) : this(width: photo.width, height: photo.height);

  /// In pixels.
  final int width, height;

  /// Quarter turns clockwise, made after the flips.
  final int turns;
  final bool flipX, flipY;

  /// Straightening, in degrees. The photo grows to keep its corners covered.
  final double angle;

  /// The part to keep, as fractions of the turned photo.
  final ui.Rect crop;
  final CanvasFit fit;

  /// Empty space on each side, as a fraction of the canvas's short side.
  final double margin;

  /// ARGB. May be see-through.
  final int background;

  double get aspect => width / height;

  CanvasSpec copyWith({
    int? width,
    int? height,
    int? turns,
    bool? flipX,
    bool? flipY,
    double? angle,
    ui.Rect? crop,
    CanvasFit? fit,
    double? margin,
    int? background,
  }) =>
      CanvasSpec(
        width: width ?? this.width,
        height: height ?? this.height,
        turns: turns ?? this.turns,
        flipX: flipX ?? this.flipX,
        flipY: flipY ?? this.flipY,
        angle: angle ?? this.angle,
        crop: crop ?? this.crop,
        fit: fit ?? this.fit,
        margin: margin ?? this.margin,
        background: background ?? this.background,
      );

  /// Everything a quarter turn clockwise.
  CanvasSpec turned() => copyWith(
        turns: (turns + 1) % 4,
        crop: ui.Rect.fromLTWH(1 - crop.bottom, crop.left, crop.height, crop.width),
        width: height,
        height: width,
      );

  /// Everything mirrored left to right, as it is seen now.
  CanvasSpec mirrored() => copyWith(
        flipX: turns.isEven ? !flipX : null,
        flipY: turns.isOdd ? !flipY : null,
        angle: -angle,
        crop: ui.Rect.fromLTWH(1 - crop.right, crop.top, crop.width, crop.height),
      );

  /// Everything mirrored top to bottom, as it is seen now.
  CanvasSpec flipped() => copyWith(
        flipX: turns.isOdd ? !flipX : null,
        flipY: turns.isEven ? !flipY : null,
        angle: -angle,
        crop: ui.Rect.fromLTWH(crop.left, 1 - crop.bottom, crop.width, crop.height),
      );

  /// This canvas at [scale] times the size, but never past the limits.
  CanvasSpec scaled(double scale) {
    final k = math.min(scale, largestScale(width, height));
    return copyWith(width: math.max(1, (width * k).round()), height: math.max(1, (height * k).round()));
  }

  static double largestScale(int w, int h) =>
      math.min(maxCanvasSide / math.max(w, h), math.sqrt(maxCanvasPixels / (w * h)));

  static bool allows(int w, int h) =>
      w > 0 && h > 0 && w <= maxCanvasSide && h <= maxCanvasSide && w * h <= maxCanvasPixels;

  /// The photo's proportions, once turned.
  double turnedAspect(ui.Image photo) =>
      turns.isEven ? photo.width / photo.height : photo.height / photo.width;

  double cropAspect(ui.Image photo) => turnedAspect(photo) * crop.width / crop.height;

  /// Draws the canvas from [photo]. The caller owns the result.
  ui.Image draw(ui.Image photo) {
    final w = width.toDouble(), h = height.toDouble();
    final pw = photo.width.toDouble(), ph = photo.height.toDouble();
    final tw = turns.isEven ? pw : ph, th = turns.isEven ? ph : pw;
    final kept = ui.Rect.fromLTWH(crop.left * tw, crop.top * th, crop.width * tw, crop.height * th);
    final box = (ui.Offset.zero & ui.Size(w, h)).deflate(margin * math.min(w, h));
    var sx = box.width / kept.width, sy = box.height / kept.height;
    if (fit == CanvasFit.cover) sx = sy = math.max(sx, sy);
    if (fit == CanvasFit.contain) sx = sy = math.min(sx, sy);
    final shown = ui.Rect.fromCenter(center: box.center, width: kept.width * sx, height: kept.height * sy);

    final rec = ui.PictureRecorder();
    final c = ui.Canvas(rec)..drawColor(ui.Color(background), ui.BlendMode.src);
    c.clipRect(box.intersect(shown), doAntiAlias: false);
    c.translate(box.center.dx, box.center.dy);
    c.scale(sx, sy);
    c.translate(tw / 2 - kept.center.dx, th / 2 - kept.center.dy);
    if (angle != 0) {
      final a = angle * math.pi / 180, s = math.sin(a).abs(), k = math.cos(a).abs();
      c.rotate(a);
      c.scale(math.max(k + s * th / tw, k + s * tw / th));
    }
    c.rotate(turns * math.pi / 2);
    c.scale(flipX ? -1 : 1, flipY ? -1 : 1);
    c.drawImage(photo, ui.Offset(-pw / 2, -ph / 2),
        ui.Paint()..filterQuality = sx > 1 ? ui.FilterQuality.high : ui.FilterQuality.medium);
    final pic = rec.endRecording();
    final image = pic.toImageSync(width, height);
    pic.dispose();
    return image;
  }

  Map<String, dynamic> toJson() => {
        'w': width,
        'h': height,
        'turns': turns,
        'fx': flipX,
        'fy': flipY,
        'angle': angle,
        'crop': [crop.left, crop.top, crop.width, crop.height],
        'fit': fit.name,
        'margin': margin,
        'bg': background,
      };

  /// Null if [j] doesn't describe a canvas this version can draw.
  static CanvasSpec? fromJson(dynamic j) {
    if (j is! Map) return null;
    final w = j['w'], h = j['h'];
    if (w is! int || h is! int || !allows(w, h)) return null;
    final c = [for (final v in j['crop'] as List) (v as num).toDouble()];
    return CanvasSpec(
      width: w,
      height: h,
      turns: (j['turns'] as int) % 4,
      flipX: j['fx'] == true,
      flipY: j['fy'] == true,
      angle: (j['angle'] as num).toDouble().clamp(-45, 45),
      crop: c[2] > 0 && c[3] > 0
          ? ui.Rect.fromLTWH(c[0], c[1], c[2], c[3])
          : const ui.Rect.fromLTWH(0, 0, 1, 1),
      fit: CanvasFit.values.asNameMap()[j['fit']] ?? CanvasFit.cover,
      margin: (j['margin'] as num).toDouble().clamp(0, 0.4),
      background: j['bg'] as int,
    );
  }
}

/// Sizes worth having one tap away.
const canvasPresets = [
  ('Square', 2048, 2048),
  ('Instagram post', 1080, 1350),
  ('Story or reel', 1080, 1920),
  ('Phone wallpaper', 1440, 3200),
  ('Full HD', 1920, 1080),
  ('4K', 3840, 2160),
  ('Desktop, ultrawide', 3440, 1440),
  ('Album cover', 3000, 3000),
  ('A4 print, 300 dpi', 2480, 3508),
  ('A5 print, 300 dpi', 1748, 2480),
  ('8 × 10 in print', 2400, 3000),
];
