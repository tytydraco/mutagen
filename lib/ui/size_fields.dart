import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../engine/canvas.dart';
import 'color_field.dart';
import 'theme.dart';

/// Width and height in pixels, typed or taken from a preset.
class SizeFields extends StatefulWidget {
  const SizeFields({
    super.key,
    required this.width,
    required this.height,
    required this.linked,
    required this.onLinked,
    required this.onChanged,
  });

  final int width, height;

  /// Whether typing one side also changes the other to keep the shape.
  final bool linked;
  final ValueChanged<bool> onLinked;

  /// [reshape] is true when the shape was meant to change too. Called with
  /// sizes that are too big as well; see [CanvasSpec.allows].
  final void Function(int width, int height, {required bool reshape}) onChanged;

  @override
  State<SizeFields> createState() => _SizeFieldsState();
}

class _SizeFieldsState extends State<SizeFields> {
  late final _w = TextEditingController(text: '${widget.width}');
  late final _h = TextEditingController(text: '${widget.height}');

  // The shape when typing began. Working from each half-typed number would
  // round the shape away.
  double? _shape;

  @override
  void didUpdateWidget(SizeFields old) {
    super.didUpdateWidget(old);
    // Leave a field alone while it says the same number, so the cursor stays.
    if (int.tryParse(_w.text) != widget.width) _w.text = '${widget.width}';
    if (int.tryParse(_h.text) != widget.height) _h.text = '${widget.height}';
  }

  @override
  void dispose() {
    _w.dispose();
    _h.dispose();
    super.dispose();
  }

  void _typed({required bool isWidth}) {
    final n = int.tryParse((isWidth ? _w : _h).text);
    if (n == null || n < 1) return;
    if (!widget.linked) {
      return widget.onChanged(isWidth ? n : widget.width, isWidth ? widget.height : n, reshape: true);
    }
    final shape = _shape ??= widget.width / widget.height;
    int other(double v) => v.round().clamp(1, 99999);
    isWidth
        ? widget.onChanged(n, other(n / shape), reshape: false)
        : widget.onChanged(other(n * shape), n, reshape: false);
  }

  Widget _field(String label, TextEditingController c, {required bool isWidth}) => Expanded(
        child: Focus(
          onFocusChange: (_) => _shape = null,
          child: TextField(
            controller: c,
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(5)],
            decoration: InputDecoration(labelText: label, suffixText: 'px', border: const OutlineInputBorder()),
            onChanged: (_) => _typed(isWidth: isWidth),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final ok = CanvasSpec.allows(widget.width, widget.height);
    String inches(int px) => (px / 300).toStringAsFixed(1);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          _field('Width', _w, isWidth: true),
          IconButton(
            onPressed: () {
              _shape = null;
              widget.onLinked(!widget.linked);
            },
            icon: Icon(widget.linked ? Icons.link : Icons.link_off, color: widget.linked ? accent : inkSoft),
            tooltip: widget.linked ? 'Shape is kept. Tap to change it freely' : 'Keep the shape',
          ),
          _field('Height', _h, isWidth: false),
        ]),
        const SizedBox(height: 8),
        Text(
          ok
              ? 'Prints at ${inches(widget.width)} × ${inches(widget.height)} in at 300 dpi.'
              : 'Too big. The limit is $maxCanvasSide px a side and ${maxCanvasPixels ~/ 1000000} megapixels.',
          style: TextStyle(fontSize: 13, color: ok ? inkSoft : accent),
        ),
        const SizedBox(height: 8),
        MenuAnchor(
          menuChildren: [
            for (final (name, w, h) in canvasPresets)
              MenuItemButton(
                onPressed: () {
                  _shape = null;
                  widget.onChanged(w, h, reshape: true);
                },
                child: Text('$name, $w × $h'),
              ),
          ],
          builder: (context, menu, _) => TextButton.icon(
            onPressed: () => menu.isOpen ? menu.close() : menu.open(),
            icon: const Icon(Icons.aspect_ratio, size: 20),
            label: const Text('Common sizes'),
          ),
        ),
      ]),
    );
  }
}

/// Choose the size and color of a new, empty canvas. Pops with both.
class NewCanvasPage extends StatefulWidget {
  const NewCanvasPage({super.key});

  @override
  State<NewCanvasPage> createState() => _NewCanvasPageState();
}

class _NewCanvasPageState extends State<NewCanvasPage> {
  int _w = 2048, _h = 2048, _color = 0xFF808080;
  bool _linked = false;

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('New canvas')),
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: ListView(padding: const EdgeInsets.symmetric(vertical: 12), children: [
                SizedBox(
                  height: 160,
                  child: Center(
                    child: AspectRatio(
                      aspectRatio: (_w / _h).clamp(0.1, 10),
                      child: CustomPaint(
                        painter: const CheckerPainter(
                            light: Color(0xFF2B2B2B), dark: Color(0xFF1F1F1F), square: 10),
                        child: Container(
                          decoration: BoxDecoration(
                            color: Color(_color), border: Border.all(color: const Color(0xFF6A6A6A))),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                SizeFields(
                  width: _w,
                  height: _h,
                  linked: _linked,
                  onLinked: (v) => setState(() => _linked = v),
                  onChanged: (w, h, {required reshape}) => setState(() {
                    _w = w;
                    _h = h;
                  }),
                ),
                const SizedBox(height: 8),
                ColorField(label: 'Background', color: _color, onChanged: (c) => setState(() => _color = c)),
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: FilledButton(
                    onPressed:
                        CanvasSpec.allows(_w, _h) ? () => Navigator.pop(context, (_w, _h, _color)) : null,
                    child: const Text('Create'),
                  ),
                ),
              ]),
            ),
          ),
        ),
      );
}
