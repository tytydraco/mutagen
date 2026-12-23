import 'dart:math' as math;
import 'dart:ui' as ui;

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
  Future<ui.Image> render(Genome g, ui.Image base, {ui.Image? original}) async {
    // The caller may dispose its images while the shaders load.
    var img = base.clone();
    final untouched = (original ?? base).clone();
    try {
      await prepare(g);
      for (final gene in g.active) {
        final next = _apply(await _program(_path(gene)), gene, img, untouched);
        img.dispose();
        img = next;
      }
      return img;
    } catch (_) {
      img.dispose();
      rethrow;
    } finally {
      untouched.dispose();
    }
  }

  /// Like [render], but finishes each step before starting the next so that a
  /// full-size export doesn't hold every step in GPU memory at once.
  Future<ui.Image> renderForExport(Genome g, ui.Image base, void Function(double) onProgress) async {
    var img = base.clone();
    final genes = g.active.toList();
    for (final (i, gene) in genes.indexed) {
      final next = await render(Genome([gene]), img, original: base);
      img.dispose();
      // Reading one pixel back makes the GPU finish.
      final probe = resize(next, 1, 1);
      await probe.toByteData();
      probe.dispose();
      img = next;
      onProgress((i + 1) / genes.length);
    }
    return img;
  }

  ui.Image _apply(ui.FragmentProgram fx, Gene g, ui.Image input, ui.Image original) {
    final spec = g.spec;
    var img = (g.fromOriginal ? original : input).clone();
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

/// A tiny summary of a picture, to spot blank results and near-duplicates.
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
    final small = Renderer._toImage(rec, 32, 16);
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
