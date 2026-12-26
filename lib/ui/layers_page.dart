import 'package:material_ui/material_ui.dart';

import '../engine/genome.dart';
import '../scope.dart';
import 'controls.dart';
import 'images.dart';
import 'scope_view.dart';
import 'theme.dart';

/// Everything on the picture or in a group as a list, frontmost first, to put
/// in order, hide, copy, group and remove. Changes count at once, and can be
/// undone.
class LayersPage extends StatelessWidget {
  const LayersPage(
      {super.key, required this.scope, required this.onEdit, required this.onAdjust, required this.onImage, required this.onFlatten});

  final LayerScope scope;

  /// Brings in an image as a layer.
  final VoidCallback onImage;

  /// Opens a filter's settings, or what is in a group.
  final ValueChanged<int> onEdit;

  /// Opens the settings of a group itself.
  final ValueChanged<int> onAdjust;

  /// Flattens the group with this id, or everything here if there is none.
  final ValueChanged<int?> onFlatten;

  @override
  Widget build(BuildContext context) => ScopeBuilder(
        scope: scope,
        builder: (context) {
          final s = scope.session, undo = s.undoLabel, redo = s.redoLabel;
          final picture = ScopePicture(scope: scope, genome: scope.genome);
          final list = ColoredBox(
              color: panel,
              child: _LayerList(scope: scope, onEdit: onEdit, onAdjust: onAdjust, onImage: onImage, onFlatten: onFlatten));
          return Scaffold(
            appBar: AppBar(
              titleSpacing: 0,
              title: Text(scope.group?.title ?? 'Layers', overflow: TextOverflow.ellipsis),
              actions: [
                IconButton(
                    onPressed: undo == null ? null : s.undo,
                    icon: const Icon(Icons.undo),
                    tooltip: undo == null ? 'Undo' : 'Undo: $undo'),
                IconButton(
                    onPressed: redo == null ? null : s.redo,
                    icon: const Icon(Icons.redo),
                    tooltip: redo == null ? 'Redo' : 'Redo: $redo'),
                TextButton.icon(
                    onPressed: scope.canFlatten ? () => onFlatten(scope.groupId) : null,
                    icon: const Icon(Icons.compress, size: 20),
                    label: const Text('Flatten')),
                const SizedBox(width: 8),
              ],
            ),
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
  const _LayerList(
      {required this.scope,
      required this.onEdit,
      required this.onAdjust,
      required this.onImage,
      required this.onFlatten});

  final LayerScope scope;
  final ValueChanged<int> onEdit, onAdjust;
  final VoidCallback onImage;
  final ValueChanged<int?> onFlatten;

  // A thumbnail is drawn again only for another object, so keep one for each.
  static final _alone = Expando<Genome>();

  /// Layers are shown by themselves, and filters on the picture.
  static Genome _thumbOf(Gene g) => _alone[g] ??= g.isLayer || g.spec.isGenerator
      ? Genome([g.plain], 0, Start.empty)
      : Genome([g.copyWith(enabled: true)]);

  bool get _hasRoom => scope.genome.genes.length < maxFilters;

  Future<void> _new(BuildContext context) async {
    final start = await showModalBottomSheet<Start>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (context) => SafeArea(
        child: SingleChildScrollView(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            ListTile(
              leading: const Icon(Icons.add_photo_alternate_outlined),
              title: const Text('Image'),
              subtitle: const Text('Bring in a picture, then place, resize or crop it.', style: TextStyle(color: inkSoft)),
              onTap: () {
                Navigator.pop(context);
                onImage();
              },
            ),
            for (final (start, icon, title, help) in [
              (Start.empty, Icons.layers_outlined, 'Empty group',
                  'A layer of its own. Fill it from Generate, then add filters that change nothing else.'),
              (Start.picture, Icons.image_outlined, 'Copy of the picture',
                  'A group that starts with the picture you opened.'),
              (Start.below, Icons.auto_fix_high, 'Group of filters',
                  'They change everything below, sharing one blend mode, opacity and area.'),
            ])
              ListTile(
                leading: Icon(icon),
                title: Text(title),
                subtitle: Text(help, style: const TextStyle(color: inkSoft)),
                onTap: () => Navigator.pop(context, start),
              ),
            const SizedBox(height: 12),
          ]),
        ),
      ),
    );
    if (start == null || !scope.exists) return;
    final g = scope.genome;
    final name = start == Start.picture ? 'Picture copy' : 'Group ${_count(scope.session.genome) + 1}';
    // A copy of the picture goes right over it, where nothing looks different yet.
    final at = start == Start.picture ? g.behind : g.genes.length;
    final group = Gene.group(Genome(const [], 0, start),
        name: name, includesBehind: start != Start.picture && g.behind > 0);
    scope.apply(g.copyWith(genes: [...g.genes]..insert(at, group)), 'New group');
    onEdit(at);
  }

  static int _count(Genome g) =>
      g.genes.fold(0, (n, x) => x.group == null ? n : n + 1 + _count(x.group!));

  @override
  Widget build(BuildContext context) {
    final g = scope.genome, layers = g.layers, last = layers.length - 1;
    return ReorderableListView.builder(
      buildDefaultDragHandles: false,
      padding: const EdgeInsets.only(top: 4, bottom: 24),
      header: Padding(
        padding: const EdgeInsets.fromLTRB(16, 4, 8, 4),
        child: Row(children: [
          Expanded(
            child: Text(
                scope.isGroup
                    ? 'Front at the top. Nothing here changes what is outside the group.'
                    : 'Front at the top. Group a layer to give it filters of its own.',
                style: const TextStyle(fontSize: 13, color: inkSoft)),
          ),
          TextButton.icon(
              onPressed: _hasRoom ? () => _new(context) : null,
              icon: const Icon(Icons.add, size: 20),
              label: const Text('Add layer')),
        ]),
      ),
      itemCount: layers.length,
      onReorderItem: (from, to) {
        if (from != to) {
          scope.apply(g.moveLayer(last - from, last - to), 'Move ${layers[last - from]?.title ?? 'picture'}');
        }
      },
      itemBuilder: (context, row) {
        final at = last - row, gene = layers[at];
        return gene == null ? _start(row) : _layer(gene, row, g.indexOfLayer(at));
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

  /// The picture, or what the filters of a group start from.
  Widget _start(int row) {
    final isPicture = scope.genome.start == Start.picture || !scope.isGroup;
    return _row(
      key: const ValueKey('picture'),
      color: raised,
      child: Row(children: [
        const SizedBox(width: 48),
        _thumb(isPicture
            ? HeldImage(scope.session.thumb, fit: BoxFit.cover)
            : const ColoredBox(color: panel, child: Icon(Icons.vertical_align_bottom, color: inkSoft))),
        const SizedBox(width: 12),
        Expanded(
          child: Text(isPicture ? 'Picture' : 'Everything below the group',
              style: const TextStyle(fontWeight: FontWeight.w600)),
        ),
        _handle(row),
        const SizedBox(width: 4),
      ]),
    );
  }

  Widget _layer(Gene gene, int row, int i) {
    final s = scope.session, g = scope.genome, name = gene.title;
    final inside = gene.group?.genes.length;
    final about = [
      if (inside != null) inside == 0 ? 'Empty' : inside == 1 ? '1 inside' : '$inside inside',
      if (inside != 0 && g.isIdle(i)) 'Nothing below it to change' else ...[
        if (gene.blend.index != 0) gene.blend.label,
        if (gene.opacity < 1) '${(gene.opacity * 100).round()}%',
        if (gene.mask.index != 0) gene.mask.label,
      ],
    ].join(', ');
    return _row(
      key: ValueKey(gene.group == null ? gene : gene.id),
      child: Row(children: [
        IconButton(
          onPressed: () => scope.apply(
              g.replace(i, gene.copyWith(enabled: !gene.enabled)), '${gene.enabled ? 'Hide' : 'Show'} $name'),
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
                _thumb(GenomeImage(renderer: s.renderer, genome: _thumbOf(gene), base: s.thumb, queued: true)),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(children: [
                        if (inside != null)
                          const Padding(
                              padding: EdgeInsets.only(right: 6),
                              child: Icon(Icons.folder_outlined, size: 18, semanticLabel: 'Group')),
                        Flexible(child: Text(name, maxLines: 1, overflow: TextOverflow.ellipsis)),
                      ]),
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
        _menu(gene, i),
        _handle(row),
        const SizedBox(width: 4),
      ]),
    );
  }

  Widget _menu(Gene gene, int i) {
    final g = scope.genome, name = gene.title, isGroup = gene.group != null;
    return PopupMenuButton<VoidCallback>(
      tooltip: 'More for $name',
      onSelected: (act) => act(),
      itemBuilder: (_) => [
        if (isGroup) menuItem(Icons.tune, 'Name, blend and area', () => onAdjust(i)),
        menuItem(Icons.create_new_folder_outlined, 'Put in a new group', () {
          scope.apply(g.wrap(i), 'Group $name');
          onEdit(i);
        }),
        for (final (k, other) in g.genes.indexed)
          if (k != i && other.group != null)
            menuItem(Icons.drive_file_move_outlined, 'Move into ${other.title}',
                () => scope.apply(g.moveInto(i, k), 'Move $name into ${other.title}'),
                enabled: other.group!.genes.length < maxFilters),
        if (scope.parent case (final up, final at)?)
          menuItem(Icons.drive_file_move_rtl_outlined, 'Move out of ${scope.group!.title}', () {
            final list = up.genome, group = list.genes[at];
            up.apply(
                list.replace(at, group.copyWith(group: g.removeAt(i))).insertAfter(
                    at,
                    gene.copyWith(
                        includesBehind: at >= list.behind && list.behind > 0,
                        fills: gene.fills || (scope.isLayer && gene.spec.isGenerator))),
                'Move $name out');
          }, enabled: scope.parent!.$1.genome.genes.length < maxFilters),
        if (isGroup) ...[
          menuItem(Icons.folder_off_outlined, 'Ungroup', () => scope.apply(g.ungroup(i), 'Ungroup $name'),
              enabled: g.canUngroup(i)),
          menuItem(Icons.compress, 'Flatten this group', () => onFlatten(gene.id),
              enabled: LayerScope(scope.session, gene.id).canFlatten),
        ],
        menuItem(Icons.copy_outlined, 'Duplicate', () => scope.apply(g.duplicate(i), 'Duplicate $name'),
            enabled: _hasRoom),
        menuItem(Icons.delete_outline, 'Remove', () => scope.apply(g.removeAt(i), 'Remove $name')),
      ],
    );
  }
}
