import 'package:material_ui/material_ui.dart';

import 'controls.dart';
import 'theme.dart';

/// A row that shows a color and opens a picker for it.
class ColorField extends StatelessWidget {
  const ColorField({super.key, required this.label, required this.color, required this.onChanged});

  final String label;

  /// ARGB.
  final int color;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) => ListTile(
        title: Text(label, style: const TextStyle(fontSize: 14)),
        trailing: _Swatch(color: color, size: 36),
        onTap: () async {
          final c = await showModalBottomSheet<int>(
            context: context,
            showDragHandle: true,
            isScrollControlled: true,
            builder: (_) => _ColorSheet(title: label, color: color),
          );
          if (c != null) onChanged(c);
        },
      );
}

class _Swatch extends StatelessWidget {
  const _Swatch({required this.color, required this.size});

  final int color;
  final double size;

  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(borderRadius: BorderRadius.circular(8)),
        foregroundDecoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8), border: Border.all(color: const Color(0xFF6A6A6A))),
        child: CustomPaint(painter: _CheckerPainter(), child: ColoredBox(color: Color(color))),
      );
}

/// The usual sign for see-through.
class _CheckerPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawColor(const Color(0xFFDDDDDD), BlendMode.src);
    const s = 6.0;
    for (var y = 0; y * s < size.height; y++) {
      for (var x = y % 2; x * s < size.width; x += 2) {
        canvas.drawRect(Rect.fromLTWH(x * s, y * s, s, s), Paint()..color = const Color(0xFF9A9A9A));
      }
    }
  }

  @override
  bool shouldRepaint(_CheckerPainter old) => false;
}

class _ColorSheet extends StatefulWidget {
  const _ColorSheet({required this.title, required this.color});

  final String title;
  final int color;

  @override
  State<_ColorSheet> createState() => _ColorSheetState();
}

class _ColorSheetState extends State<_ColorSheet> {
  static const _common = [
    0xFFFFFFFF, 0xFFF3EBDD, 0xFF808080, 0xFF000000, 0xFF101A3A, 0xFFE4572E, 0xFFF2B134, 0xFF2A9D8F, 0x00000000, //
  ];

  // Kept as hue, saturation and brightness: black would otherwise forget its hue.
  late HSVColor _hsv = HSVColor.fromColor(Color(widget.color));
  late final _hex = TextEditingController(text: _text);

  int get _argb => _hsv.toColor().toARGB32();
  String get _text => (_argb & 0xFFFFFF).toRadixString(16).padLeft(6, '0').toUpperCase();

  void _set(HSVColor c) => setState(() {
        _hsv = c;
        _hex.text = _text;
      });

  @override
  void dispose() {
    _hex.dispose();
    super.dispose();
  }

  Widget _slider(String label, double v, HSVColor Function(double) make, {bool rainbow = false}) => LabeledSlider(
        label: label,
        valueText: rainbow ? '${(v * 360).round()}°' : '${(v * 100).round()}%',
        value: v,
        rainbow: rainbow,
        onStart: () {},
        onChanged: (t) => _set(make(t)),
      );

  @override
  Widget build(BuildContext context) => SafeArea(
        child: SingleChildScrollView(
          padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom + 16),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
              child: Row(children: [
                _Swatch(color: _argb, size: 48),
                const SizedBox(width: 12),
                SizedBox(
                  width: 130,
                  child: TextField(
                    controller: _hex,
                    decoration: const InputDecoration(labelText: 'Hex', prefixText: '#', isDense: true),
                    onChanged: (v) {
                      final n = v.length == 6 ? int.tryParse(v, radix: 16) : null;
                      if (n != null) setState(() => _hsv = HSVColor.fromColor(Color(0xFF000000 | n)));
                    },
                  ),
                ),
                const Spacer(),
                FilledButton(onPressed: () => Navigator.pop(context, _argb), child: const Text('Use')),
              ]),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Wrap(spacing: 8, runSpacing: 8, children: [
                for (final c in _common)
                  Semantics(
                    button: true,
                    label: c == 0 ? 'Transparent' : '#${(c & 0xFFFFFF).toRadixString(16).padLeft(6, '0')}',
                    child: InkWell(
                      borderRadius: BorderRadius.circular(8),
                      onTap: () => _set(HSVColor.fromColor(Color(c))),
                      child: _Swatch(color: c, size: 44),
                    ),
                  ),
              ]),
            ),
            const SizedBox(height: 8),
            _slider('Hue', _hsv.hue / 360, (t) => _hsv.withHue(t * 360 % 360), rainbow: true),
            _slider('Saturation', _hsv.saturation, _hsv.withSaturation),
            _slider('Brightness', _hsv.value, _hsv.withValue),
            _slider('Opacity', _hsv.alpha, _hsv.withAlpha),
          ]),
        ),
      );
}

/// A title above a group of settings.
class SectionTitle extends StatelessWidget {
  const SectionTitle(this.text, {super.key, this.help});

  final String text;
  final String? help;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 20, 16, 10),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(text, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 16)),
          if (help case final h?) Text(h, style: const TextStyle(color: inkSoft, fontSize: 13)),
        ]),
      );
}
