import 'package:material_ui/material_ui.dart';

import '../engine/genome.dart';
import '../session.dart';
import 'images.dart';
import 'theme.dart';
import 'zoom_view.dart';

/// Everything on the picture as a list, frontmost first, to put in order, hide,
/// copy and remove. Changes count at once, and can be undone.
class LayersPage extends StatelessWidget {
  const LayersPage({super.key, required this.session, required this.onEdit, required this.onFlatten});

  final Session session;
  final ValueChanged<int> onEdit;
  final VoidCallback onFlatten;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: session,
        builder: (context, _) {
          final s = session, undo = s.undoLabel, redo = s.redoLabel;
          final picture = PictureView(session: s, genome: s.genome);
          final list = ColoredBox(color: panel, child: _LayerList(session: s, onEdit: onEdit));
          return Scaffold(
            appBar: AppBar(title: const Text('Layers'), actions: [
              IconButton(
                  onPressed: undo == null ? null : s.undo,
                  icon: const Icon(Icons.undo),
                  tooltip: undo == null ? 'Undo' : 'Undo: $undo'),
              IconButton(
                  onPressed: redo == null ? null : s.redo,
                  icon: const Icon(Icons.redo),
                  tooltip: redo == null ? 'Redo' : 'Redo: $redo'),
              TextButton.icon(
                  onPressed: s.canFlatten ? onFlatten : null,
                  icon: const Icon(Icons.compress, size: 20),
                  label: const Text('Flatten')),
              const SizedBox(width: 8),
            ]),
            body: SafeArea(
              child: LayoutBuilder(
                builder: (context, box) => box.maxWidth >= 800
                    ? Row(children: [
                        Expanded(child: Padding(padding: const EdgeInsets.all(16), child: picture)),
                        SizedBox(width: 440, child: list),
                      ])
                    : Column(children: [
                        SizedBox(height: box.maxHeight * 0.42, width: double.infinity, child: picture),
                        Expanded(child: list),
                      ]),
              ),
            ),
          );
        },
      );
}

class _LayerList extends StatelessWidget {
  const _LayerList({required this.session, required this.onEdit});

  final Session session;
  final ValueChanged<int> onEdit;

  // A thumbnail is drawn again only for another object, so keep one for each.
  static final _alone = Expando<Genome>();

  @override
  Widget build(BuildContext context) {
    final s = session, g = s.genome, layers = g.layers, last = layers.length - 1;
    return ReorderableListView.builder(
      buildDefaultDragHandles: false,
      padding: const EdgeInsets.only(top: 4, bottom: 24),
      header: const Padding(
        padding: EdgeInsets.fromLTRB(16, 8, 16, 8),
        child: Text('Front at the top. Put a layer below the picture to see it through see-through parts.',
            style: TextStyle(fontSize: 13, color: inkSoft)),
      ),
      itemCount: layers.length,
      onReorderItem: (from, to) {
        if (from != to) {
          s.apply(g.moveLayer(last - from, last - to), 'Move ${layers[last - from]?.spec.name ?? 'picture'}');
        }
      },
      itemBuilder: (context, row) {
        final at = last - row, gene = layers[at];
        return gene == null
            ? _picture(row)
            : _filter(gene, row, at > g.behind ? at - 1 : at);
      },
    );
  }

  Widget _handle(int row) => ReorderableDragStartListener(
        index: row,
        child: const SizedBox(
          width: 44,
          height: 56,
          child: Icon(Icons.drag_handle, color: inkSoft, semanticLabel: 'Drag to move'),
        ),
      );

  Widget _row({required Key key, required Widget child, Color color = Colors.transparent}) => Material(
        key: key,
        color: color,
        child: SizedBox(height: 64, child: child),
      );

  Widget _thumb(Widget child) => ClipRRect(
        borderRadius: BorderRadius.circular(8),
        child: SizedBox.square(dimension: 48, child: child),
      );

  Widget _picture(int row) => _row(
        key: const ValueKey('picture'),
        color: raised,
        child: Row(children: [
          const SizedBox(width: 40),
          _thumb(HeldImage(session.thumb, fit: BoxFit.cover)),
          const SizedBox(width: 12),
          const Expanded(child: Text('Picture', style: TextStyle(fontWeight: FontWeight.w600))),
          _handle(row),
          const SizedBox(width: 4),
        ]),
      );

  Widget _filter(Gene gene, int row, int i) {
    final s = session, g = s.genome, name = gene.spec.name;
    final about = g.isIdle(i)
        ? 'Nothing behind it to change'
        : [
            if (gene.blend.index != 0) gene.blend.label,
            if (gene.opacity < 1) '${(gene.opacity * 100).round()}%',
            if (gene.mask.index != 0) gene.mask.label,
          ].join(', ');
    return _row(
      key: ObjectKey(gene),
      child: Row(children: [
        IconButton(
          onPressed: () => s.apply(g.replace(i, gene.copyWith(enabled: !gene.enabled)),
              '${gene.enabled ? 'Hide' : 'Show'} $name'),
          icon: Icon(gene.enabled ? Icons.visibility : Icons.visibility_off),
          color: gene.enabled ? null : inkSoft,
          tooltip: '${gene.enabled ? 'Hide' : 'Show'} $name',
        ),
        Expanded(
          child: InkWell(
            onTap: () => onEdit(i),
            child: Opacity(
              opacity: gene.enabled ? 1 : 0.5,
              child: Row(children: [
                _thumb(GenomeImage(
                    renderer: s.renderer,
                    genome: _alone[gene] ??= Genome([gene.copyWith(enabled: true)]),
                    base: s.thumb,
                    queued: true)),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(name, maxLines: 1, overflow: TextOverflow.ellipsis),
                      Text(about.isEmpty ? gene.spec.category : about,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 13, color: inkSoft)),
                    ],
                  ),
                ),
              ]),
            ),
          ),
        ),
        IconButton(
          onPressed: g.genes.length < maxFilters ? () => s.apply(g.duplicate(i), 'Duplicate $name') : null,
          icon: const Icon(Icons.copy_outlined, size: 20),
          tooltip: 'Duplicate $name',
        ),
        IconButton(
          onPressed: () => s.apply(g.removeAt(i), 'Remove $name'),
          icon: const Icon(Icons.delete_outline),
          tooltip: 'Remove $name',
        ),
        _handle(row),
        const SizedBox(width: 4),
      ]),
    );
  }
}
