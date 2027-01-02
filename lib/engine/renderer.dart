import 'dart:async';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'filter.dart';
import 'genome.dart';
import 'layer_image.dart';
import 'neon.dart';

/// What stays the same all through one render.
typedef _Job = ({
  ui.Image original,
  Map<LayerImage, ui.Image> pictures,
  Future<void> Function(ui.Image)? afterStep,
});

/// Runs a [Genome] over an image on the GPU.
class Renderer {
  final Map<String, Future<ui.FragmentProgram>> _programs = {};
  late ui.FragmentProgram _blender, _smallBlur;
  double _flip = 0;

  /// How wide the finished picture is, whatever size it is drawn at now.
  int? canvasWidth;
  Future<void>? _ready;

  /// The last results of [_neon], newest first. Changing what comes after it, or
  /// showing it in many blend modes, would otherwise repeat all of its work.
  final List<({NeonJob job, ui.Image result})> _neons = [];
  static const _maxNeons = 3, _maxNeonSize = 4500000;

  Future<ui.FragmentProgram> _program(String path) =>
      _programs[path] ??= ui.FragmentProgram.fromAsset(path);

  static String _path(Gene g) => 'shaders/fx/${g.filterId}.frag';

  /// Some OpenGL backends hand a rendered image back upside down when a shader
  /// samples it. Rather than guess by platform, draw a white-over-black image
  /// through a shader once and see which way up it comes out.
  Future<void> init() => _ready ??= () async {
        _blender = await _program('shaders/compose.frag');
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

  /// Loads every shader [g] needs. After this, only flattened layers still
  /// take time to read.
  Future<void> prepare(Genome g) async {
    await init();
    await Future.wait([
      for (final x in g.deepActive)
        if (x.group == null && x.image == null) _program(_path(x)),
    ]);
  }

  /// Renders [g] over [base] at the size of [base]. The caller owns the result.
  ///
  /// [original] is what genes with [Gene.fromOriginal] read, if not [base].
  Future<ui.Image> render(Genome g, ui.Image base, {ui.Image? original}) => _render(g, base, original ?? base);

  /// Like [render], but finishes each step before starting the next so that a
  /// full-size export doesn't hold every step in GPU memory at once.
  Future<ui.Image> renderForExport(Genome g, ui.Image base, void Function(double) onProgress) {
    final steps = g.deepActive.length;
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
    final input = base.clone(), untouched = original.clone();
    final pictures = <LayerImage, ui.Image>{};
    try {
      await prepare(g);
      for (final layer in {for (final x in g.deepActive) ?x.image}) {
        pictures[layer] = await layer.open(math.max(base.width, base.height));
      }
      return await _paint(g, input, (original: untouched, pictures: pictures, afterStep: afterStep));
    } finally {
      input.dispose();
      untouched.dispose();
      for (final p in pictures.values) {
        p.dispose();
      }
    }
  }

  /// Draws [g] starting from [input], which stays the caller's. With [fills],
  /// that is a layer being made, which generators fill instead of keeping its
  /// shape.
  Future<ui.Image> _paint(Genome g, ui.Image input, _Job job, {bool fills = false}) async {
    ui.Image nothing() => _plain(input.width, input.height, const ui.Color(0x00000000));
    fills = switch (g.start) {
      Start.below => fills,
      Start.picture => false,
      Start.empty || Start.layer => true,
    };
    var img = switch (g.start) {
      Start.below || Start.layer => input.clone(),
      Start.picture => job.original.clone(),
      Start.empty => nothing(),
    };
    // The layers behind the picture, until something merges them into it.
    ui.Image? back;
    try {
      Future<ui.Image> step(Gene gene, ui.Image under, bool fills) async {
        final top = await _top(gene, under, job, fills);
        final next = _compose(gene, under, top);
        under.dispose();
        await job.afterStep?.call(next);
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
        back = await step(gene, back ?? nothing(), true);
      }
      for (final gene in g.activeInFront) {
        if (gene.includesBehind && back != null) merge();
        img = await step(gene, img, fills);
      }
      if (back != null) merge();
      return img;
    } catch (_) {
      img.dispose();
      back?.dispose();
      rethrow;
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

  /// What [g] makes of [input], before blending over it.
  Future<ui.Image> _top(Gene g, ui.Image input, _Job job, bool fills) async {
    final from = g.fromOriginal ? job.original : input;
    if (g.group case final group?) return _paint(group, from, job, fills: fills);
    if (g.image case final layer?) return _place(g, job.pictures[layer]!, input.width, input.height);
    final spec = g.spec;
    if (spec.onProcessor) return _neon(g, from);
    final fx = await _program(_path(g));
    // What a generator draws is as see-through as its input. In a layer of its
    // own there is no input yet, and it fills the canvas.
    var img = (fills || g.fills || spec.isLayer) && spec.isGenerator
        ? _plain(input.width, input.height, const ui.Color(0xFFFFFFFF))
        : from.clone();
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
    return img;
  }

  Future<ui.Image> _neon(Gene g, ui.Image input) async {
    final (w, h) = (input.width, input.height);
    final data = await input.toByteData(format: ui.ImageByteFormat.rawStraightRgba);
    final [radius, intensity] = g.values;
    final job = (
      pixels: Uint8List.sublistView(data!),
      width: w,
      height: h,
      radius: radius,
      intensity: intensity,
      scale: w / (canvasWidth ?? w),
    );
    for (final known in _neons) {
      if (_isSame(known.job, job)) return known.result.clone();
    }
    final pixels = await neon(job);
    // Images are made from colors that are multiplied by their alpha.
    for (var i = 3; i < pixels.length; i += 4) {
      final a = pixels[i];
      if (a == 255) continue;
      for (var c = i - 3; c < i; c++) {
        pixels[c] = (pixels[c] * a / 255).round();
      }
    }
    final made = Completer<ui.Image>();
    ui.decodeImageFromPixels(pixels, w, h, ui.PixelFormat.rgba8888, made.complete);
    final image = await made.future;
    // Drawn like every other step, or it could come out upside down.
    final out = resize(image, w, h);
    image.dispose();
    if (w * h <= _maxNeonSize) {
      _neons.insert(0, (job: job, result: out.clone()));
      if (_neons.length > _maxNeons) _neons.removeLast().result.dispose();
    }
    return out;
  }

  static bool _isSame(NeonJob a, NeonJob b) {
    if (a.width != b.width || a.height != b.height || a.scale != b.scale) return false;
    if (a.radius != b.radius || a.intensity != b.intensity) return false;
    final x = Uint32List.sublistView(a.pixels), y = Uint32List.sublistView(b.pixels);
    for (var i = 0; i < x.length; i++) {
      if (x[i] != y[i]) return false;
    }
    return true;
  }

  /// Lays [top] over [input] the way [g] says. Disposes [top] unless that is
  /// the result.
  ui.Image _compose(Gene g, ui.Image input, ui.Image top) {
    if (g.isPlain && !g.isLayer) return top;
    final s = _blender.fragmentShader();
    _set4(s, 'uRes', input.width.toDouble(), input.height.toDouble(), _flip, g.seed);
    _set4(s, 'uA', g.opacity, g.blend.index.toDouble(), g.mask.index.toDouble(), g.maskInvert ? 1 : 0);
    _set4(s, 'uB', g.maskPosition, g.maskSoftness, g.maskScale, g.maskAngle * math.pi / 180);
    _set4(s, 'uC', g.affects.index.toDouble(), g.isLayer ? 1 : 0, 0, 0);
    s.setImageSampler(0, input, filterQuality: ui.FilterQuality.low);
    s.setImageSampler(1, top, filterQuality: ui.FilterQuality.low);
    final out = _draw(s, input.width, input.height);
    top.dispose();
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

  /// Draws [src], which is [g]'s picture, where [g] puts it on [w] by [h].
  ui.Image _place(Gene g, ui.Image src, int w, int h) {
    final [fit, size, x, y, turn, mirror, ...] = g.values;
    final c = g.crop, whole = ui.Size(g.image!.width.toDouble(), g.image!.height.toDouble());
    final part = ui.Size(math.max(1, whole.width * c.width), math.max(1, whole.height * c.height));
    final kx = w / part.width, ky = h / part.height;
    final (sx, sy) = switch (fit.round()) {
      0 => (math.min(kx, ky), math.min(kx, ky)),
      1 => (math.max(kx, ky), math.max(kx, ky)),
      2 => (kx, ky),
      _ => (w / (canvasWidth ?? w), w / (canvasWidth ?? w)),
    };
    final flips = mirror.round();
    final rec = ui.PictureRecorder();
    ui.Canvas(rec)
      ..translate(x * w, y * h)
      ..rotate(turn * math.pi / 180)
      ..scale(flips == 1 || flips == 3 ? -size : size, flips >= 2 ? -size : size)
      ..drawImageRect(
        src,
        ui.Rect.fromLTRB(c.left * src.width, c.top * src.height, c.right * src.width, c.bottom * src.height),
        ui.Rect.fromCenter(center: ui.Offset.zero, width: part.width * sx, height: part.height * sy),
        ui.Paint()..filterQuality = ui.FilterQuality.medium,
      );
    return _toImage(rec, w, h);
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
