import 'dart:math' as math;
import 'dart:ui' as ui;

import 'filter.dart';
import 'genome.dart';

/// Runs a [Genome] over an image on the GPU.
class Renderer {
  final Map<String, Future<ui.FragmentProgram>> _programs = {};
  late ui.FragmentProgram _compose, _smallBlur;
  double _flip = 0;
  Future<void>? _ready;

  Future<ui.FragmentProgram> _program(String path) =>
      _programs[path] ??= ui.FragmentProgram.fromAsset(path);

  static String _path(Gene g) => 'shaders/fx/${g.filterId}.frag';

  /// Some OpenGL backends hand a rendered image back upside down when a shader
  /// samples it. Rather than guess by platform, draw a white-over-black image
  /// through a shader once and see which way up it comes out.
  Future<void> init() => _ready ??= () async {
        _compose = await _program('shaders/compose.frag');
        _smallBlur = await _program('shaders/blur.frag');
        final rec = ui.PictureRecorder();
        final c = ui.Canvas(rec);
        c.drawRect(const ui.Rect.fromLTWH(0, 0, 8, 8), ui.Paint()..color = const ui.Color(0xFF000000));
        c.drawRect(const ui.Rect.fromLTWH(0, 0, 8, 4), ui.Paint()..color = const ui.Color(0xFFFFFFFF));
        final card = _toImage(rec, 8, 8);
        final gene = Gene(filterId: 'contrast', values: const [0, 0, 0.5]);
        final out = _runPass(await _program(_path(gene)), gene, card, null, 0);
        final data = await out.toByteData();
        _flip = data!.getUint8(0) < 128 ? 1 : 0;
        card.dispose();
        out.dispose();
      }();

  /// Loads every shader [g] needs. After this, [render] does no waiting.
  Future<void> prepare(Genome g) async {
    await init();
    await Future.wait([for (final x in g.active) _program(_path(x))]);
  }

  /// Renders [g] over [base] at the size of [base]. The caller owns the result.
  ///
  /// [original] is what genes with [Gene.fromOriginal] read, if not [base].
  Future<ui.Image> render(Genome g, ui.Image base, {ui.Image? original}) => _render(g, base, original ?? base);

  /// Like [render], but finishes each step before starting the next so that a
  /// full-size export doesn't hold every step in GPU memory at once.
  Future<ui.Image> renderForExport(Genome g, ui.Image base, void Function(double) onProgress) {
    final steps = g.active.length;
    var done = 0;
    return _render(g, base, base, afterStep: (image) async {
      // Reading one pixel back makes the GPU finish.
      final probe = resize(image, 1, 1);
      await probe.toByteData();
      probe.dispose();
      onProgress(++done / steps);
    });
  }

  Future<ui.Image> _render(Genome g, ui.Image base, ui.Image original,
      {Future<void> Function(ui.Image)? afterStep}) async {
    // The caller may dispose its images while the shaders load.
    var img = base.clone();
    final untouched = original.clone();
    // The layers behind the picture, until something merges them into it.
    ui.Image? back;
    try {
      await prepare(g);
      Future<ui.Image> step(Gene gene, ui.Image input, {bool isBehind = false}) async {
        final next = _apply(await _program(_path(gene)), gene, input, untouched, isBehind: isBehind);
        input.dispose();
        await afterStep?.call(next);
        return next;
      }

      void merge() {
        final all = _stack(back!, img);
        img.dispose();
        back!.dispose();
        back = null;
        img = all;
      }

      for (final gene in g.activeBehind) {
        back = await step(gene, back ?? _plain(img.width, img.height, const ui.Color(0x00000000)), isBehind: true);
      }
      for (final gene in g.activeInFront) {
        if (gene.includesBehind && back != null) merge();
        img = await step(gene, img);
      }
      if (back != null) merge();
      return img;
    } catch (_) {
      img.dispose();
      back?.dispose();
      rethrow;
    } finally {
      untouched.dispose();
    }
  }

  static ui.Image _plain(int w, int h, ui.Color color) {
    final rec = ui.PictureRecorder();
    ui.Canvas(rec).drawColor(color, ui.BlendMode.src);
    return _toImage(rec, w, h);
  }

  static ui.Image _stack(ui.Image back, ui.Image front) {
    final rec = ui.PictureRecorder();
    ui.Canvas(rec)
      ..drawImage(back, ui.Offset.zero, ui.Paint())
      ..drawImage(front, ui.Offset.zero, ui.Paint());
    return _toImage(rec, back.width, back.height);
  }

  ui.Image _apply(ui.FragmentProgram fx, Gene g, ui.Image input, ui.Image original, {required bool isBehind}) {
    final spec = g.spec;
    // What a generator draws is as see-through as its input. Behind the picture
    // there is no input yet, and it fills the canvas.
    var img = isBehind && spec.isGenerator
        ? _plain(input.width, input.height, const ui.Color(0xFFFFFFFF))
        : (g.fromOriginal ? original : input).clone();
    for (var pass = 0; pass < spec.passes; pass++) {
      ui.Image? blurred;
      if (spec.blurParam case final p?) {
        blurred = _blur(img, g.values[p] * spec.blurScale * math.min(img.width, img.height) * 0.5);
      }
      final next = _runPass(fx, g, img, blurred, pass);
      img.dispose();
      blurred?.dispose();
      img = next;
    }
    final needsCompose =
        g.opacity < 1 || g.blend.index != 0 || g.mask.index != 0 || g.affects.index != 0;
    if (!needsCompose) return img;

    final s = _compose.fragmentShader();
    _set4(s, 'uRes', input.width.toDouble(), input.height.toDouble(), _flip, g.seed);
    _set4(s, 'uA', g.opacity, g.blend.index.toDouble(), g.mask.index.toDouble(), g.maskInvert ? 1 : 0);
    _set4(s, 'uB', g.maskPosition, g.maskSoftness, g.maskScale, g.maskAngle * math.pi / 180);
    _set4(s, 'uC', g.affects.index.toDouble(), 0, 0, 0);
    s.setImageSampler(0, input, filterQuality: ui.FilterQuality.low);
    s.setImageSampler(1, img, filterQuality: ui.FilterQuality.low);
    final out = _draw(s, input.width, input.height);
    img.dispose();
    return out;
  }

  ui.Image _runPass(ui.FragmentProgram p, Gene g, ui.Image input, ui.Image? blurred, int pass) {
    final s = p.fragmentShader();
    final v = [
      for (var i = 0; i < 12; i++)
        i < g.values.length ? g.spec.params[i].toShader(g.values[i]) : 0.0,
    ];
    _set4(s, 'uRes', input.width.toDouble(), input.height.toDouble(), _flip, g.seed);
    _set4(s, 'uA', v[0], v[1], v[2], v[3]);
    _set4(s, 'uB', v[4], v[5], v[6], v[7]);
    _set4(s, 'uC', v[8], v[9], v[10], v[11]);
    if (g.spec.params.any((p) => p.kind == ParamKind.palette)) {
      final stops = g.stops;
      for (var i = 0; i < maxStops; i++) {
        final (at, color) = stops[math.min(i, stops.length - 1)];
        _set4(s, 'uK$i', (color >> 16 & 255) / 255, (color >> 8 & 255) / 255, (color & 255) / 255, at);
      }
    }
    if (g.spec.passes > 1) {
      _tryUniform(() => s.getUniformVec2('uPass').set(pass.toDouble(), g.spec.passes.toDouble()));
    }
    s.setImageSampler(0, input, filterQuality: ui.FilterQuality.low);
    if (blurred != null) s.setImageSampler(1, blurred, filterQuality: ui.FilterQuality.low);
    return _draw(s, input.width, input.height);
  }

  static ui.Image _draw(ui.FragmentShader s, int w, int h) {
    final rec = ui.PictureRecorder();
    ui.Canvas(rec).drawRect(ui.Rect.fromLTWH(0, 0, w.toDouble(), h.toDouble()), ui.Paint()..shader = s);
    final img = _toImage(rec, w, h);
    s.dispose();
    return img;
  }

  static ui.Image _toImage(ui.PictureRecorder rec, int w, int h) {
    final pic = rec.endRecording();
    final img = pic.toImageSync(w, h);
    pic.dispose();
    return img;
  }

  ui.Image _blur(ui.Image src, double sigma) {
    if (sigma < 1.5) {
      final s = _smallBlur.fragmentShader();
      _set4(s, 'uRes', src.width.toDouble(), src.height.toDouble(), _flip, 0);
      _set4(s, 'uA', math.max(sigma, 0.05), 0, 0, 0);
      s.setImageSampler(0, src, filterQuality: ui.FilterQuality.low);
      return _draw(s, src.width, src.height);
    }
    // Flutter caps the radius. Past that, blur a smaller copy instead, which
    // looks the same and keeps previews and exports alike.
    if (sigma > 300) {
      final small = resize(src, math.max(1, src.width ~/ 2), math.max(1, src.height ~/ 2));
      final out = _blur(small, sigma / 2);
      small.dispose();
      return out;
    }
    final rec = ui.PictureRecorder();
    final c = ui.Canvas(rec);
    final rect = ui.Rect.fromLTWH(0, 0, src.width.toDouble(), src.height.toDouble());
    c.saveLayer(rect, ui.Paint()
      ..imageFilter = ui.ImageFilter.blur(sigmaX: sigma, sigmaY: sigma, tileMode: ui.TileMode.clamp));
    c.drawImage(src, ui.Offset.zero, ui.Paint());
    c.restore();
    return _toImage(rec, src.width, src.height);
  }

  /// Scales [src] to [w] by [h]. The caller owns the result.
  static ui.Image resize(ui.Image src, int w, int h) {
    final rec = ui.PictureRecorder();
    ui.Canvas(rec).drawImageRect(
      src,
      ui.Rect.fromLTWH(0, 0, src.width.toDouble(), src.height.toDouble()),
      ui.Rect.fromLTWH(0, 0, w.toDouble(), h.toDouble()),
      ui.Paint()..filterQuality = ui.FilterQuality.medium,
    );
    return _toImage(rec, w, h);
  }

  /// Scales [src] down so its long side is at most [long].
  static ui.Image fit(ui.Image src, int long) {
    final k = math.min(1.0, long / math.max(src.width, src.height));
    return resize(src, math.max(1, (src.width * k).round()), math.max(1, (src.height * k).round()));
  }

  static void _set4(ui.FragmentShader s, String name, double a, double b, double c, double d) =>
      _tryUniform(() => s.getUniformVec4(name).set(a, b, c, d));

  /// The shader compiler drops uniforms that a filter never reads, and looking
  /// one of those up throws.
  static void _tryUniform(void Function() set) {
    try {
      set();
    } on ArgumentError {
      // Not used by this filter.
    }
  }
}
