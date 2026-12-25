import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import '../engine/canvas.dart';
import '../engine/renderer.dart';
import '../session.dart';
import 'color_field.dart';
import 'controls.dart';
import 'crop_box.dart';
import 'images.dart';
import 'size_fields.dart';
import 'theme.dart';

/// Set the canvas size, and crop and turn the photo on it. Pops with the new
/// [CanvasSpec], or null.
class CanvasPage extends StatefulWidget {
  const CanvasPage({super.key, required this.session});

  final Session session;

  @override
  State<CanvasPage> createState() => _CanvasPageState();
}

class _CanvasPageState extends State<CanvasPage> {
  static const _shapes = [
    ('Free', null), ('1:1', 1.0), ('4:5', 4 / 5), ('3:4', 3 / 4), ('2:3', 2 / 3), ('9:16', 9 / 16), //
    ('5:4', 5 / 4), ('4:3', 4 / 3), ('3:2', 3 / 2), ('16:9', 16 / 9), ('21:9', 21 / 9),
  ];

  late CanvasSpec _spec = widget.session.canvas;
  late final ui.Image _photo = Renderer.fit(widget.session.photo, 1000);

  /// Canvas pixels for each pixel of the photo, so a crop keeps its detail.
  late double _density = _measureDensity();

  /// The shape the crop box is held to, or null for any shape.
  double? _shape;
  bool _linked = true;
  bool _showResult = false;

  /// The turned photo with no crop, and the finished canvas. Both small.
  ui.Image? _turned, _result;

  @override
  void initState() {
    super.initState();
    _redraw();
  }

  @override
  void dispose() {
    for (final i in [_photo, _turned, _result]) {
      i?.dispose();
    }
    super.dispose();
  }

  double _measureDensity() => _spec.width / (_spec.crop.width * _photoWidth(_spec));

  double _photoWidth(CanvasSpec s) =>
      (s.turns.isEven ? widget.session.photo.width : widget.session.photo.height).toDouble();

  void _redraw() {
    final aspect = _spec.turnedAspect(_photo);
    final whole = CanvasSpec(
      width: aspect >= 1 ? 900 : math.max(1, (900 * aspect).round()),
      height: aspect >= 1 ? math.max(1, (900 / aspect).round()) : 900,
      fit: CanvasFit.stretch,
      turns: _spec.turns,
      flipX: _spec.flipX,
      flipY: _spec.flipY,
      angle: _spec.angle,
    );
    final old = [_turned, _result];
    _turned = whole.draw(_photo);
    _result = _spec.scaled(700 / math.max(_spec.width, _spec.height)).draw(_photo);
    // The preview draws from the old ones until it has been rebuilt.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      for (final i in old) {
        i?.dispose();
      }
    });
  }

  void _set(CanvasSpec s, {bool? showResult}) => setState(() {
        _spec = s;
        if (showResult != null) _showResult = showResult;
        _redraw();
      });

  /// Crops, and lets the canvas follow at the same level of detail.
  void _crop(Rect crop) {
    if (_spec.fit != CanvasFit.cover) return _set(_spec.copyWith(crop: crop));
    final w = crop.width * _photoWidth(_spec) * _density;
    final h = _shape != null ? w / _shape! : w / _spec.copyWith(crop: crop).cropAspect(_photo);
    _set(_spec.copyWith(crop: crop, width: math.max(1, w.round()), height: math.max(1, h.round())));
  }

  Rect _cropFor(CanvasSpec s, double shape) => largestCrop(shape / s.turnedAspect(_photo), s.crop);

  void _pickShape(double? shape) {
    _shape = shape;
    _showResult = false;
    if (shape == null) return setState(() {});
    if (_spec.fit != CanvasFit.cover) _spec = _spec.copyWith(fit: CanvasFit.cover);
    _crop(_cropFor(_spec, shape));
  }

  void _resize(int w, int h, {required bool reshape}) {
    var s = _spec.copyWith(width: w, height: h);
    if (!CanvasSpec.allows(w, h)) return setState(() => _spec = s);
    if (reshape && s.fit == CanvasFit.cover) {
      _shape = w / h;
      s = s.copyWith(crop: _cropFor(s, w / h));
    }
    _set(s);
    _density = _measureDensity();
  }

  void _pickFit(CanvasFit fit) {
    var s = _spec.copyWith(fit: fit);
    if (fit == CanvasFit.cover) {
      _shape = s.aspect;
      s = s.copyWith(crop: _cropFor(s, s.aspect));
    } else {
      _shape = null;
      s = s.copyWith(crop: const Rect.fromLTWH(0, 0, 1, 1));
    }
    _set(s, showResult: fit != CanvasFit.cover);
    _density = _measureDensity();
  }

  void _turn() {
    if (_shape case final s?) _shape = 1 / s;
    _set(_spec.turned());
  }

  void _reset() {
    _shape = null;
    _linked = true;
    final p = widget.session.photo;
    // A blank canvas is a tiny flat picture, so its own size means nothing.
    _set(
        widget.session.current.picture.isBlank
            ? CanvasSpec(
                width: _spec.width, height: _spec.height, fit: CanvasFit.stretch, background: _spec.background)
            : CanvasSpec.of(p),
        showResult: false);
    _density = _measureDensity();
  }

  bool _sameShape(double? a, double? b) => a == null || b == null ? a == b : (a - b).abs() < 0.005;

  @override
  Widget build(BuildContext context) {
    final ok = CanvasSpec.allows(_spec.width, _spec.height);
    final preview = Column(children: [
      Expanded(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: _showResult
              ? GenomeImage(
                  renderer: widget.session.renderer,
                  genome: widget.session.genome,
                  base: _result!,
                  fit: BoxFit.contain)
              : CropBox(
                  image: _turned!,
                  crop: _spec.crop,
                  shape: _shape == null ? null : _shape! / _spec.turnedAspect(_photo),
                  onChanged: _crop),
        ),
      ),
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
        child: SegmentedButton<bool>(
          segments: const [
            ButtonSegment(value: false, label: Text('Crop')),
            ButtonSegment(value: true, label: Text('Result')),
          ],
          selected: {_showResult},
          showSelectedIcon: false,
          onSelectionChanged: (v) => setState(() => _showResult = v.first),
        ),
      ),
    ]);
    final controls = ListView(padding: const EdgeInsets.only(bottom: 24), children: [
      const SectionTitle('Size'),
      SizeFields(
        width: _spec.width,
        height: _spec.height,
        linked: _linked,
        onLinked: (v) => setState(() => _linked = v),
        onChanged: _resize,
      ),
      const SectionTitle('Crop shape'),
      SizedBox(
        height: 48,
        child: ListView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          children: [
            for (final (name, shape) in _shapes)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: ChoiceChip(
                  label: Text(name),
                  selected: _spec.fit == CanvasFit.cover && _sameShape(shape, _shape),
                  showCheckmark: false,
                  onSelected: (_) => _pickShape(shape),
                ),
              ),
          ],
        ),
      ),
      const SectionTitle('Turn'),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Row(children: [
          for (final (icon, tip, act) in [
            (Icons.rotate_90_degrees_cw_outlined, 'Turn right', _turn),
            (Icons.swap_horiz, 'Mirror left to right', () => _set(_spec.mirrored())),
            (Icons.swap_vert, 'Mirror top to bottom', () => _set(_spec.flipped())),
          ])
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: IconButton.filledTonal(
                  onPressed: act, icon: Icon(icon), tooltip: tip, constraints: const BoxConstraints.tightFor(width: 56, height: 48)),
            ),
        ]),
      ),
      LabeledSlider(
        label: 'Straighten',
        valueText: '${_spec.angle.toStringAsFixed(1)}°',
        value: (_spec.angle + 45) / 90,
        onStart: () {},
        onChanged: (t) => _set(_spec.copyWith(angle: ((t * 90 - 45) * 2).round() / 2)),
        onReset: () => _set(_spec.copyWith(angle: 0)),
      ),
      const SizedBox(height: 8),
      ExpansionTile(
        title: const Text('Fit, border and background'),
        shape: const Border(),
        initiallyExpanded:
            _spec.fit != CanvasFit.cover || _spec.margin > 0 || widget.session.current.picture.isBlank,
        children: [
        const SectionTitle('When the shapes differ'),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          SegmentedButton<CanvasFit>(
            segments: [for (final f in CanvasFit.values) ButtonSegment(value: f, label: Text(f.label))],
            selected: {_spec.fit},
            showSelectedIcon: false,
            onSelectionChanged: (v) => _pickFit(v.first),
          ),
          const SizedBox(height: 6),
          Text(_spec.fit.help, style: const TextStyle(fontSize: 13, color: inkSoft)),
        ]),
      ),
      const SizedBox(height: 8),
      LabeledSlider(
        label: 'Border',
        valueText: '${(_spec.margin * 100).round()}%',
        value: _spec.margin / 0.4,
        onStart: () {},
        onChanged: (t) => _set(_spec.copyWith(margin: t * 0.4), showResult: true),
      ),
      ColorField(
        label: 'Background',
        color: _spec.background,
        onChanged: (c) => _set(_spec.copyWith(background: c), showResult: true),
      ),
        ],
      ),
      const Padding(
        padding: EdgeInsets.fromLTRB(16, 8, 16, 0),
        child: Text('Your filters stay, and the photo itself is never cut, so you can change any of this later.',
            style: TextStyle(fontSize: 13, color: inkSoft)),
      ),
    ]);
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
            onPressed: () => Navigator.pop(context), icon: const Icon(Icons.close), tooltip: 'Cancel'),
        title: const Text('Canvas'),
        actions: [
          TextButton(onPressed: _reset, child: const Text('Reset')),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: FilledButton(onPressed: ok ? () => Navigator.pop(context, _spec) : null, child: const Text('Done')),
          ),
        ],
      ),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, box) => box.maxWidth >= 800
              ? Row(children: [
                  Expanded(child: preview),
                  SizedBox(width: 400, child: Material(color: panel, child: controls)),
                ])
              : Column(children: [
                  // Give way to the keyboard, or the size fields would be hidden.
                  if (box.maxHeight > 420) SizedBox(height: box.maxHeight * 0.44, child: preview),
                  Expanded(child: Material(color: panel, child: controls)),
                ]),
        ),
      ),
    );
  }
}
