import 'package:material_ui/material_ui.dart';

import '../session.dart';
import 'color_field.dart';

class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key, required this.session});

  final Session session;

  Widget _padded(Widget child) => Padding(padding: const EdgeInsets.symmetric(horizontal: 16), child: child);

  Widget _segments<T>(List<(T, String)> all, T now, ValueChanged<T> set) => _padded(Align(
        alignment: Alignment.centerLeft,
        child: SegmentedButton<T>(
          segments: [for (final (v, label) in all) ButtonSegment(value: v, label: Text(label))],
          selected: {now},
          showSelectedIcon: false,
          onSelectionChanged: (v) => set(v.first),
        ),
      ));

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Settings')),
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 640),
              child: ListenableBuilder(
                listenable: session,
                builder: (context, _) {
                  final s = session;
                  return ListView(padding: const EdgeInsets.only(bottom: 24), children: [
                    const SectionTitle('Slider range',
                        help: 'Lets sliders for sizes, strengths and counts go past their usual limits, '
                            'up to a safe outer limit. Values past the usual limit show in pink. '
                            'Percentages and full turns stay as they are.'),
                    _segments([for (final r in SliderRange.values) (r, r.label)], s.sliderRange,
                        (v) => s.change(() => s.sliderRange = v)),
                    const SectionTitle('Guide lines', help: 'Shown over the picture, never saved into it.'),
                    _segments([for (final g in Guides.values) (g, g.label)], s.guides,
                        (v) => s.change(() => s.guides = v)),
                    const SectionTitle('Preview quality',
                        help: 'Fast suits older phones. Pictures are always saved at full size.'),
                    _segments([for (final q in PreviewQuality.values) (q, q.label)], s.quality,
                        (v) => s.change(() => s.quality = v)),
                  ]);
                },
              ),
            ),
          ),
        ),
      );
}

/// Draws the chosen guide lines over a picture shown with [BoxFit.contain].
class GuideLines extends StatelessWidget {
  const GuideLines({super.key, required this.guides, required this.aspect});

  final Guides guides;
  final double aspect;

  @override
  Widget build(BuildContext context) => guides == Guides.none
      ? const SizedBox()
      : IgnorePointer(
          child: Center(
            child: AspectRatio(
                aspectRatio: aspect, child: CustomPaint(painter: _GuidePainter(guides), size: Size.infinite)),
          ),
        );
}

class _GuidePainter extends CustomPainter {
  _GuidePainter(this.guides);

  final Guides guides;

  @override
  void paint(Canvas canvas, Size size) {
    final at = switch (guides) {
      Guides.none => const <double>[],
      Guides.thirds => const [1 / 3, 2 / 3],
      Guides.center => const [0.5],
      Guides.golden => const [0.382, 0.618],
      Guides.grid => const [1 / 8, 2 / 8, 3 / 8, 4 / 8, 5 / 8, 6 / 8, 7 / 8],
    };
    // A dark edge keeps the light line visible on any picture.
    for (final (width, color) in const [(3.0, Color(0x55000000)), (1.0, Color(0xCCFFFFFF))]) {
      final p = Paint()
        ..strokeWidth = width
        ..color = color;
      for (final t in at) {
        canvas.drawLine(Offset(size.width * t, 0), Offset(size.width * t, size.height), p);
        canvas.drawLine(Offset(0, size.height * t), Offset(size.width, size.height * t), p);
      }
    }
  }

  @override
  bool shouldRepaint(_GuidePainter old) => old.guides != guides;
}
