import 'package:material_ui/material_ui.dart';

import '../session.dart';
import 'images.dart';
import 'theme.dart';

/// Every picture so far, laid out by parent and child. Tap one to return to it.
class TreePage extends StatelessWidget {
  const TreePage({super.key, required this.session});

  final Session session;

  static const _w = 76.0, _h = 76.0, _dx = 92.0, _dy = 118.0, _pad = 40.0;

  /// Leaves take the next free column; parents sit midway over their children.
  Map<int, Offset> _layout() {
    final children = <int?, List<int>>{};
    for (final n in session.nodes.values) {
      // A pruned parent leaves its children as roots of their own.
      (children[session.nodes.containsKey(n.parent) ? n.parent : null] ??= []).add(n.id);
    }
    final at = <int, Offset>{};
    var column = 0.0;
    double place(int id, int depth) {
      final xs = [for (final c in children[id] ?? const <int>[]) place(c, depth + 1)];
      final x = xs.isEmpty ? column++ : (xs.first + xs.last) / 2;
      at[id] = Offset(_pad + x * _dx, _pad + depth * _dy);
      return x;
    }

    for (final r in children[null] ?? const <int>[]) {
      place(r, 0);
    }
    return at;
  }

  @override
  Widget build(BuildContext context) {
    final at = _layout();
    var size = Size.zero;
    for (final o in at.values) {
      size = Size(
        o.dx + _w + _pad > size.width ? o.dx + _w + _pad : size.width,
        o.dy + _dy + _pad > size.height ? o.dy + _dy + _pad : size.height,
      );
    }
    final line = {for (final n in session.lineage) n.id};
    return Scaffold(
      appBar: AppBar(title: const Text('Family tree')),
      body: LayoutBuilder(builder: (context, box) {
        // Open with the current picture in the middle.
        final here = at[session.currentId]! + const Offset(_w / 2, _h / 2);
        final shift = Offset(box.maxWidth / 2, box.maxHeight / 2) - here;
        return InteractiveViewer(
          constrained: false,
          minScale: 0.2,
          maxScale: 3,
          boundaryMargin: EdgeInsets.symmetric(horizontal: box.maxWidth, vertical: box.maxHeight),
          transformationController: TransformationController(
              Matrix4.translationValues(shift.dx, shift.dy, 0)),
          child: SizedBox.fromSize(
            size: size,
            child: CustomPaint(
              painter: _Branches(session.nodes, at, line),
              child: Stack(children: [
                for (final n in session.nodes.values)
                  Positioned(
                    left: at[n.id]!.dx,
                    top: at[n.id]!.dy,
                    width: _w,
                    child: GestureDetector(
                      onTap: () {
                        Navigator.pop(context);
                        session.goTo(n.id);
                      },
                      child: Column(children: [
                        Container(
                          height: _h,
                          width: _w,
                          clipBehavior: Clip.antiAlias,
                          decoration: BoxDecoration(borderRadius: BorderRadius.circular(10), color: raised),
                          foregroundDecoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(10),
                            border: n.id == session.currentId ? Border.all(color: accent, width: 3) : null,
                          ),
                          child: GenomeImage(
                              renderer: session.renderer, genome: n.genome, base: session.mini, queued: true),
                        ),
                        Text(n.label,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 11, color: inkSoft)),
                      ]),
                    ),
                  ),
              ]),
            ),
          ),
        );
      }),
    );
  }
}

class _Branches extends CustomPainter {
  _Branches(this.nodes, this.at, this.line);

  final Map<int, Node> nodes;
  final Map<int, Offset> at;
  final Set<int> line;

  @override
  void paint(Canvas canvas, Size size) {
    for (final n in nodes.values) {
      final from = at[n.parent], to = at[n.id];
      if (from == null || to == null) continue;
      final a = from + const Offset(TreePage._w / 2, TreePage._h + 16), b = to + const Offset(TreePage._w / 2, 0);
      final mid = (a.dy + b.dy) / 2;
      canvas.drawPath(
        Path()
          ..moveTo(a.dx, a.dy)
          ..cubicTo(a.dx, mid, b.dx, mid, b.dx, b.dy),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = line.contains(n.id) ? 3 : 1.5
          ..color = line.contains(n.id) ? accent : const Color(0xFF6A6A6A),
      );
    }
  }

  @override
  bool shouldRepaint(_Branches old) => true;
}
