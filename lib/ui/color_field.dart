import 'package:material_ui/material_ui.dart';

import 'color_picker.dart';
import 'theme.dart';

/// A row that shows a color and opens a picker for it.
class ColorField extends StatelessWidget {
  const ColorField({super.key, required this.label, required this.color, required this.onChanged, this.withOpacity = true});

  final String label;

  /// ARGB.
  final int color;
  final ValueChanged<int> onChanged;
  final bool withOpacity;

  @override
  Widget build(BuildContext context) => ListTile(

        title: Text(label, style: const TextStyle(fontSize: 14)),
        trailing: _Swatch(color: color, size: 36),
        onTap: () async {
          final c = await showModalBottomSheet<int>(
            context: context,
            showDragHandle: true,
            isScrollControlled: true,
            builder: (_) => _ColorSheet(title: label, color: color, withOpacity: withOpacity),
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
        child: CustomPaint(painter: CheckerPainter(), child: ColoredBox(color: Color(color))),
      );
}

/// The usual sign for see-through.
class CheckerPainter extends CustomPainter {
  const CheckerPainter({this.light = const Color(0xFFDDDDDD), this.dark = const Color(0xFF9A9A9A), this.square = 6});

  final Color light, dark;
  final double square;

  @override
  void paint(Canvas canvas, Size size) {
    canvas
      ..clipRect(Offset.zero & size)
      ..drawColor(light, BlendMode.src);
    final s = square, paint = Paint()..color = dark;
    for (var y = 0; y * s < size.height; y++) {
      for (var x = y % 2; x * s < size.width; x += 2) {
        canvas.drawRect(Rect.fromLTWH(x * s, y * s, s, s), paint);
      }
    }
  }

  @override
  bool shouldRepaint(CheckerPainter old) => false;
}

class _ColorSheet extends StatefulWidget {
  const _ColorSheet({required this.title, required this.color, required this.withOpacity});

  final String title;
  final int color;
  final bool withOpacity;

  @override
  State<_ColorSheet> createState() => _ColorSheetState();
}

class _ColorSheetState extends State<_ColorSheet> {
  static const _common = [
    0xFFFFFFFF, 0xFFF3EBDD, 0xFF808080, 0xFF000000, 0xFF101A3A, 0xFFE4572E, 0xFFF2B134, 0xFF2A9D8F, 0x00000000, //
  ];

  late int _color = widget.color;

  // Loads a tapped swatch into the picker.
  int _picker = 0;

  @override
  Widget build(BuildContext context) => SafeArea(
        child: SingleChildScrollView(
          padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom + 16),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
              child: Row(children: [
                _Swatch(color: _color, size: 48),
                const Spacer(),
                FilledButton(onPressed: () => Navigator.pop(context, _color), child: const Text('Use')),
              ]),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Wrap(spacing: 8, runSpacing: 8, children: [
                for (final c in _common)
                  if (widget.withOpacity || c != 0)
                  Semantics(
                    button: true,
                    label: c == 0 ? 'Transparent' : '#${(c & 0xFFFFFF).toRadixString(16).padLeft(6, '0')}',
                    child: InkWell(
                      borderRadius: BorderRadius.circular(8),
                      onTap: () => setState(() {
                        _color = c;
                        _picker++;
                      }),
                      child: _Swatch(color: c, size: 44),
                    ),
                  ),
              ]),
            ),
            const SizedBox(height: 12),
            ColorPicker(
              key: ValueKey(_picker),
              color: _color,
              withOpacity: widget.withOpacity,
              onChanged: (c) => setState(() => _color = c),
            ),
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
