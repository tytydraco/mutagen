import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'controls.dart';

/// Picks an exact color: by eye on a field of shades, with sliders for hue,
/// saturation and brightness or red, green and blue, or by its hex code.
///
/// Give it a new key to load another [color] from outside.
class ColorPicker extends StatefulWidget {
  const ColorPicker({super.key, required this.color, required this.onChanged, this.withOpacity = false});

  /// ARGB.
  final int color;
  final ValueChanged<int> onChanged;
  final bool withOpacity;

  @override
  State<ColorPicker> createState() => _ColorPickerState();
}

class _ColorPickerState extends State<ColorPicker> {
  // Kept as hue, saturation and brightness: black would otherwise forget its hue.
  late HSVColor _hsv = HSVColor.fromColor(Color(widget.color));
  late final _hex = TextEditingController(text: _hexText);
  bool _rgb = false;

  int get _argb => _hsv.toColor().toARGB32();
  String get _hexText => (_argb & 0xFFFFFF).toRadixString(16).padLeft(6, '0').toUpperCase();

  @override
  void dispose() {
    _hex.dispose();
    super.dispose();
  }

  void _set(HSVColor c, {bool typed = false}) {
    setState(() {
      _hsv = c;
      if (!typed) _hex.text = _hexText;
    });
    widget.onChanged(_argb);
  }

  /// Sets the color without its opacity, and keeps the hue of a grey.
  void _setRgb(int rgb, {bool typed = false}) {
    // Naming a color means wanting to see it.
    final alpha = _hsv.alpha == 0 ? 1.0 : _hsv.alpha;
    final c = HSVColor.fromColor(Color(0xFF000000 | rgb)).withAlpha(alpha);
    _set(c.saturation == 0 || c.value == 0 ? c.withHue(_hsv.hue) : c, typed: typed);
  }

  Widget _slider(String label, double v, ValueChanged<double> set, {String? text, bool rainbow = false}) =>
      LabeledSlider(
          label: label,
          valueText: text ?? '${(v * 100).round()}%',
          value: v,
          rainbow: rainbow,
          onStart: () {},
          onChanged: set);

  Widget _channel(String label, int shift) {
    final v = _argb >> shift & 255;
    return _slider(label, v / 255, (t) => _setRgb(_argb & 0xFFFFFF & ~(255 << shift) | (t * 255).round() << shift),
        text: '$v');
  }

  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: SizedBox(
            height: 150,
            child: _ShadeField(
                hsv: _hsv, onChanged: (s, v) => _set(_hsv.withSaturation(s).withValue(v))),
          ),
        ),
        _slider('Hue', _hsv.hue / 360, (t) => _set(_hsv.withHue(t * 360 % 360)),
            text: '${_hsv.hue.round()}°', rainbow: true),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 6, 16, 4),
          child: Row(children: [
            SizedBox(
              width: 120,
              child: TextField(
                controller: _hex,
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp('[0-9a-fA-F]')),
                  LengthLimitingTextInputFormatter(6),
                ],
                decoration: const InputDecoration(labelText: 'Hex', prefixText: '#', isDense: true),
                onChanged: (v) {
                  final n = v.length == 6 ? int.tryParse(v, radix: 16) : null;
                  if (n != null) _setRgb(n, typed: true);
                },
              ),
            ),
            const Spacer(),
            SegmentedButton<bool>(
              segments: const [
                ButtonSegment(value: false, label: Text('HSB')),
                ButtonSegment(value: true, label: Text('RGB')),
              ],
              selected: {_rgb},
              showSelectedIcon: false,
              onSelectionChanged: (v) => setState(() => _rgb = v.first),
            ),
          ]),
        ),
        if (_rgb) ...[
          _channel('Red', 16),
          _channel('Green', 8),
          _channel('Blue', 0),
        ] else ...[
          _slider('Saturation', _hsv.saturation, (t) => _set(_hsv.withSaturation(t))),
          _slider('Brightness', _hsv.value, (t) => _set(_hsv.withValue(t))),
        ],
        if (widget.withOpacity) _slider('Opacity', _hsv.alpha, (t) => _set(_hsv.withAlpha(t))),
      ]);
}

/// Every shade of one hue: more saturated to the right, brighter to the top.
class _ShadeField extends StatelessWidget {
  const _ShadeField({required this.hsv, required this.onChanged});

  final HSVColor hsv;
  final void Function(double saturation, double value) onChanged;

  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, box) {
        void at(Offset p) => onChanged(
            (p.dx / box.maxWidth).clamp(0.0, 1.0), 1 - (p.dy / box.maxHeight).clamp(0.0, 1.0));
        return Semantics(
          label: 'Saturation and brightness. There are sliders for both below',
          child: RawGestureDetector(
            gestures: {
              _GrabRecognizer: GestureRecognizerFactoryWithHandlers<_GrabRecognizer>(
                _GrabRecognizer.new,
                (r) => r
                  ..onDown = ((d) => at(d.localPosition))
                  ..onUpdate = (d) => at(d.localPosition),
              ),
            },
            child: CustomPaint(painter: _ShadePainter(hsv), size: Size.infinite),
          ),
        );
      });
}

/// Takes a touch at once, so that the page around doesn't scroll with it.
class _GrabRecognizer extends PanGestureRecognizer {
  @override
  void addAllowedPointer(PointerDownEvent event) {
    super.addAllowedPointer(event);
    resolve(GestureDisposition.accepted);
  }
}

class _ShadePainter extends CustomPainter {
  _ShadePainter(this.hsv);

  final HSVColor hsv;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size, shape = RRect.fromRectAndRadius(rect, const Radius.circular(10));
    void fill(Gradient g) => canvas.drawRRect(shape, Paint()..shader = g.createShader(rect));
    fill(LinearGradient(colors: [Colors.white, HSVColor.fromAHSV(1, hsv.hue, 1, 1).toColor()]));
    fill(const LinearGradient(
        begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0x00000000), Colors.black]));
    drawHandle(canvas, Offset(hsv.saturation * size.width, (1 - hsv.value) * size.height), 11,
        hsv.withAlpha(1).toColor());
  }

  @override
  bool shouldRepaint(_ShadePainter old) => old.hsv != hsv;
}

/// A round grip filled with [color], visible on any background.
void drawHandle(Canvas canvas, Offset at, double radius, Color color, {Color ring = Colors.white}) {
  canvas
    ..drawCircle(at, radius + 1.5, Paint()..color = const Color(0xAA000000))
    ..drawCircle(at, radius, Paint()..color = ring)
    ..drawCircle(at, radius - 3, Paint()..color = color);
}
