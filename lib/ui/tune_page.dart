import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../engine/blend.dart';
import '../engine/filter.dart';
import '../engine/genome.dart';
import '../engine/mutate.dart';
import '../session.dart';
import 'controls.dart';
import 'filter_browser.dart';
import 'images.dart';
import 'previews.dart';
import 'settings_page.dart';
import 'theme.dart';

/// One version of a gene to choose from.
typedef GeneOption = ({Gene gene, String label, String? group});

/// Edit a recipe by hand. Pops with the new [Genome], or null if unchanged.
class TunePage extends StatefulWidget {
  const TunePage({super.key, required this.session, required this.genome, this.adding});

  final Session session;
  final Genome genome;

  /// A filter to add on opening.
  final FilterSpec? adding;

  @override
  State<TunePage> createState() => _TunePageState();
}

class _TunePageState extends State<TunePage> {
  late Genome _g = widget.genome;
  late final _original = widget.session.thumb.clone();
  final List<Genome> _undo = [], _redo = [];
  // Which card is open, and a key per gene so that cards keep their identity.
  late int _open = _g.genes.length - 1;
  late List<Key> _keys = [for (final _ in _g.genes) UniqueKey()];
  bool _comparing = false;
  final _mutator = Mutator(math.Random());

  @override
  void initState() {
    super.initState();
    if (widget.adding case final f?) _insert(f);
  }

  @override
  void dispose() {
    _original.dispose();
    super.dispose();
  }

  bool get _changed => !identical(_g, widget.genome);

  /// Call before a change, so that a whole slider drag undoes as one step.
  void _checkpoint() {
    _undo.add(_g);
    _redo.clear();
  }

  void _set(Genome g) => setState(() => _g = g);

  void _change(Genome g) {
    _checkpoint();
    _set(g);
  }

  void _travel(List<Genome> from, List<Genome> to) {
    if (from.isEmpty) return;
    to.add(_g);
    setState(() {
      _g = from.removeLast();
      _keys = [for (final _ in _g.genes) UniqueKey()];
      _open = math.min(_open, _g.genes.length - 1);
    });
  }

  void _insert(FilterSpec spec) {
    _checkpoint();
    _g = _g.insert(_g.genes.length, Gene(filterId: spec.id, seed: math.Random().nextInt(1000).toDouble()));
    _keys = [..._keys, UniqueKey()];
    _open = _g.genes.length - 1;
  }

  Future<void> _add() async {
    final spec = await Navigator.push(
      context,
      MaterialPageRoute<FilterSpec>(
        builder: (context) => Scaffold(
          appBar: AppBar(title: const Text('Add a filter')),
          body: SafeArea(
            child: FilterBrowser(
                session: widget.session, genome: _g, onPick: (f) => Navigator.pop(context, f)),
          ),
        ),
      ),
    );
    if (spec != null && mounted) setState(() => _insert(spec));
  }

  /// Opens a page of different versions of gene [i], each drawn as the whole
  /// recipe would come out with it.
  Future<void> _browse(int i, String title, List<GeneOption> Function() make, {bool shuffle = false}) async {
    final renderer = widget.session.renderer;
    final after = _g.genes.sublist(i + 1), now = _g.genes[i];
    final base = await renderer.render(Genome(_g.genes.sublist(0, i)), _original);
    if (!mounted) return base.dispose();
    final route = MaterialPageRoute<Gene>(
      builder: (_) => PreviewPage<Gene>(
        title: title,
        renderer: renderer,
        base: base,
        original: _original,
        canShuffle: shuffle,
        isSelected: (g) => identical(g, now),
        make: () => [
          for (final o in make())
            PreviewItem(o.gene, Genome([o.gene.copyWith(enabled: true), ...after]), o.label, group: o.group),
        ],
      ),
    );
    final gene = await Navigator.push(context, route);
    // The page is still sliding away and may yet draw from this image.
    route.completed.then((_) => base.dispose());
    if (gene != null && !identical(gene, now) && mounted) _change(_g.replace(i, gene));
  }

  void _variations(int i) {
    final gene = _g.genes[i];
    _browse(i, 'Variations', shuffle: true, () => [
          for (var k = 0; k < 30; k++) (gene: _mutator.redraw(gene), label: '', group: null),
        ]);
  }

  void _remove(int i) {
    _checkpoint();
    setState(() {
      _g = _g.removeAt(i);
      _keys = [..._keys]..removeAt(i);
      _open = -1;
    });
  }

  void _duplicate(int i) {
    _checkpoint();
    setState(() {
      _g = _g.insert(i + 1, _g.genes[i]);
      _keys = [..._keys]..insert(i + 1, UniqueKey());
      _open = i + 1;
    });
  }

  void _move(int from, int to) {
    _checkpoint();
    setState(() {
      final openKey = _open >= 0 ? _keys[_open] : null;
      _g = _g.move(from, to);
      final keys = [..._keys];
      keys.insert(to, keys.removeAt(from));
      _keys = keys;
      _open = openKey == null ? -1 : _keys.indexOf(openKey);
    });
  }

  Future<void> _leave() async {
    if (!_changed) return Navigator.pop(context);
    final keep = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Keep your changes?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Discard')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Keep')),
        ],
      ),
    );
    if (keep != null && mounted) Navigator.pop(context, keep ? _g : null);
  }

  @override
  Widget build(BuildContext context) {
    final preview = GestureDetector(
      onLongPressStart: (_) => setState(() => _comparing = true),
      onLongPressEnd: (_) => setState(() => _comparing = false),
      child: Stack(fit: StackFit.expand, children: [
        InteractiveViewer(
          maxScale: 8,
          child: _comparing
              ? HeldImage(widget.session.work, fit: BoxFit.contain)
              : GenomeImage(
                  renderer: widget.session.renderer,
                  genome: _g,
                  base: widget.session.work,
                  fit: BoxFit.contain),
        ),
        GuideLines(guides: widget.session.guides, aspect: widget.session.aspect),
        if (_comparing)
          const Align(alignment: Alignment.topCenter, child: Chip(label: Text('Original'))),
      ]),
    );
    final list = _g.genes.isEmpty
        ? const Center(child: Text('No filters yet. Add one to begin.', style: TextStyle(color: inkSoft)))
        : ReorderableListView.builder(
            buildDefaultDragHandles: false,
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 88),
            itemCount: _g.genes.length,
            onReorderItem: _move,
            itemBuilder: (context, i) => _GeneCard(
              key: _keys[i],
              index: i,
              gene: _g.genes[i],
              open: i == _open,
              onToggleOpen: () => setState(() => _open = _open == i ? -1 : i),
              onStart: _checkpoint,
              onChanged: (gene) => _set(_g.replace(i, gene)),
              onBrowse: (title, make) => _browse(i, title, make),
              onVariations: () => _variations(i),
              onRandomize: () => _change(_g.replace(i, _mutator.tweakGene(_g.genes[i], 0.8))),
              onDuplicate: _g.genes.length < maxGenesByHand ? () => _duplicate(i) : null,
              onRemove: () => _remove(i),
            ),
          );
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _leave();
      },
      child: Scaffold(
        appBar: AppBar(
          leading: IconButton(onPressed: _leave, icon: const Icon(Icons.close), tooltip: 'Close'),
          title: const Text('Tune'),
          actions: [
            IconButton(
                onPressed: _undo.isEmpty ? null : () => _travel(_undo, _redo),
                icon: const Icon(Icons.undo),
                tooltip: 'Undo'),
            IconButton(
                onPressed: _redo.isEmpty ? null : () => _travel(_redo, _undo),
                icon: const Icon(Icons.redo),
                tooltip: 'Redo'),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: FilledButton(
                onPressed: () => Navigator.pop(context, _changed ? _g : null),
                child: const Text('Done'),
              ),
            ),
          ],
        ),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: _g.genes.length < maxGenesByHand ? _add : null,
          icon: const Icon(Icons.add),
          label: Text(_g.genes.length < maxGenesByHand ? 'Add filter' : '$maxGenesByHand filters is the limit'),
        ),
        body: SafeArea(
          child: LayoutBuilder(
            builder: (context, box) => box.maxWidth >= 800
                ? Row(children: [
                    Expanded(child: Padding(padding: const EdgeInsets.all(16), child: preview)),
                    SizedBox(width: 400, child: ColoredBox(color: panel, child: list)),
                  ])
                : Column(children: [
                    SizedBox(height: box.maxHeight * 0.44, width: double.infinity, child: preview),
                    Expanded(child: ColoredBox(color: panel, child: list)),
                  ]),
          ),
        ),
      ),
    );
  }
}

class _GeneCard extends StatelessWidget {
  const _GeneCard({
    super.key,
    required this.index,
    required this.gene,
    required this.open,
    required this.onToggleOpen,
    required this.onStart,
    required this.onChanged,
    required this.onBrowse,
    required this.onVariations,
    required this.onRandomize,
    required this.onDuplicate,
    required this.onRemove,
  });

  final int index;
  final Gene gene;
  final bool open;
  final VoidCallback onToggleOpen, onStart, onVariations, onRandomize, onRemove;
  final void Function(String title, List<GeneOption> Function() make) onBrowse;
  final VoidCallback? onDuplicate;
  final ValueChanged<Gene> onChanged;

  void _set(Gene g) {
    onStart();
    onChanged(g);
  }

  Widget _fraction(String label, double v, Gene Function(double) make) => LabeledSlider(
        label: label,
        valueText: '${(v * 100).round()}%',
        value: v,
        onStart: onStart,
        onChanged: (t) => onChanged(make(t)),
      );

  /// A choice among [options], where [make] gives the gene with one chosen.
  Widget _choice<T extends Enum>(String label, List<T> options, T now, String Function(T) name, Gene Function(T) make,
          {String Function(T)? group}) =>
      OptionPicker(
        label: label,
        options: [for (final o in options) name(o)],
        index: options.indexOf(now),
        onChanged: (i) => _set(make(options[i])),
        onBrowse: () => onBrowse(label, () => [
              for (final o in options)
                (gene: o == now ? gene : make(o), label: name(o), group: group?.call(o)),
            ]),
      );

  @override
  Widget build(BuildContext context) {
    final spec = gene.spec;
    final summary = [
      gene.blend.label,
      if (gene.opacity < 1) '${(gene.opacity * 100).round()}%',
      if (gene.affects != AffectKind.all) gene.affects.label.toLowerCase(),
      if (gene.mask != MaskKind.none) gene.mask.label.toLowerCase(),
    ].join(', ');
    return Card(
      color: open ? const Color(0xFF292929) : raised,
      margin: const EdgeInsets.symmetric(vertical: 4),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onToggleOpen,
          child: SizedBox(
            height: 60,
            child: Row(children: [
              ReorderableDragStartListener(
                index: index,
                child: const SizedBox(
                    width: 44, height: 60, child: Icon(Icons.drag_indicator, color: inkSoft)),
              ),
              Expanded(
                child: Opacity(
                  opacity: gene.enabled ? 1 : 0.45,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(spec.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontWeight: FontWeight.w600)),
                      Text(summary,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 13, color: inkSoft)),
                    ],
                  ),
                ),
              ),
              IconButton(
                onPressed: () => _set(gene.copyWith(locked: !gene.locked)),
                icon: Icon(gene.locked ? Icons.lock : Icons.lock_open,
                    size: 20, color: gene.locked ? accent : inkSoft),
                tooltip: gene.locked ? 'Let mutation change this' : 'Protect from mutation',
              ),
              IconButton(
                onPressed: () => _set(gene.copyWith(enabled: !gene.enabled)),
                icon: Icon(gene.enabled ? Icons.visibility : Icons.visibility_off,
                    size: 20, color: gene.enabled ? ink : inkSoft),
                tooltip: gene.enabled ? 'Hide' : 'Show',
              ),
            ]),
          ),
        ),
        if (open) ...[
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
            child: FilledButton.tonalIcon(
                onPressed: onVariations, icon: const Icon(Icons.grid_view, size: 20), label: const Text('See variations')),
          ),
          _choice('Blend mode', blendsByGroup, gene.blend, (b) => b.label, (b) => gene.copyWith(blend: b),
              group: (b) => b.group),
          _fraction('Opacity', gene.opacity, (v) => gene.copyWith(opacity: v)),
          const Divider(height: 20, indent: 16, endIndent: 16),
          for (final (i, p) in spec.params.indexed)
            ParamControl(
              spec: p,
              value: gene.values[i],
              onStart: onStart,
              onChanged: (v) => onChanged(gene.withValue(i, v)),
              onBrowse: () => onBrowse('${spec.name}: ${p.name.toLowerCase()}', () => [
                    for (final (k, c) in p.choices.indexed)
                      (gene: k == gene.values[i] ? gene : gene.withValue(i, k.toDouble()), label: c, group: null),
                  ]),
            ),
          const Divider(height: 20, indent: 16, endIndent: 16),
          _choice('Changes', AffectKind.values, gene.affects, (a) => a.label, (a) => gene.copyWith(affects: a)),
          if (index > 0)
            SwitchListTile(
              dense: true,
              title: const Text('Start from the original picture', style: TextStyle(fontSize: 14)),
              subtitle: const Text('Then blend over the filters above', style: TextStyle(fontSize: 13)),
              value: gene.fromOriginal,
              onChanged: (v) => _set(gene.copyWith(fromOriginal: v)),
            ),
          _choice('Where', MaskKind.values, gene.mask, (m) => m.label, (m) => gene.copyWith(mask: m)),
          if (gene.mask != MaskKind.none) ...[
            _fraction('Position', gene.maskPosition, (v) => gene.copyWith(maskPosition: v)),
            _fraction('Edge softness', gene.maskSoftness, (v) => gene.copyWith(maskSoftness: v)),
            if (gene.mask.scaled)
              LabeledSlider(
                label: 'Scale',
                valueText: gene.maskScale.toStringAsFixed(1),
                value: gene.maskScale / 20,
                onStart: onStart,
                onChanged: (t) => onChanged(gene.copyWith(maskScale: math.max(0.5, t * 20))),
              ),
            if (gene.mask.hasAngle)
              LabeledSlider(
                label: 'Angle',
                valueText: '${gene.maskAngle.round()}°',
                value: gene.maskAngle / 360,
                onStart: onStart,
                onChanged: (t) => onChanged(gene.copyWith(maskAngle: t * 360)),
              ),
            SwitchListTile(
              dense: true,
              title: const Text('Swap inside and outside', style: TextStyle(fontSize: 14)),
              value: gene.maskInvert,
              onChanged: (v) => _set(gene.copyWith(maskInvert: v)),
            ),
          ],
          Padding(
            padding: const EdgeInsets.fromLTRB(8, 4, 8, 8),
            child: Wrap(alignment: WrapAlignment.spaceBetween, children: [
              TextButton.icon(
                  onPressed: onRandomize, icon: const Icon(Icons.casino_outlined), label: const Text('Randomize')),
              if (spec.seeded || gene.mask.seeded) TextButton.icon(
                  onPressed: () => _set(gene.copyWith(seed: math.Random().nextInt(1000).toDouble())),
                  icon: const Icon(Icons.grain),
                  label: const Text('New pattern')),
              TextButton.icon(
                  onPressed: () => _set(gene.copyWith(values: [for (final p in spec.params) p.def])),
                  icon: const Icon(Icons.restart_alt),
                  label: const Text('Reset')),
              TextButton.icon(
                  onPressed: onDuplicate, icon: const Icon(Icons.copy), label: const Text('Duplicate')),
              TextButton.icon(
                  onPressed: onRemove, icon: const Icon(Icons.delete_outline), label: const Text('Remove')),
            ]),
          ),
        ],
      ]),
    );
  }
}
