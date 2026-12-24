import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import '../engine/genome.dart';
import '../engine/renderer.dart';
import 'images.dart';
import 'theme.dart';

/// Something to choose by its looks: [genome] drawn over the picker's picture.
class PreviewItem<T> {
  const PreviewItem(this.value, this.genome, this.label, {this.group});

  final T value;
  final Genome genome;
  final String label;
  final String? group;
}

/// A scrolling grid of previews, with a heading above each group.
class PreviewGrid<T> extends StatelessWidget {
  const PreviewGrid({
    super.key,
    required this.renderer,
    required this.base,
    required this.original,
    required this.items,
    required this.onPick,
    this.isSelected,
    this.primary,
  });

  final Renderer renderer;
  final ui.Image base, original;
  final List<PreviewItem<T>> items;
  final ValueChanged<T> onPick;
  final bool Function(T)? isSelected;

  /// Passed on to the scroll view.
  final bool? primary;

  @override
  Widget build(BuildContext context) {
    final groups = <String?, List<PreviewItem<T>>>{};
    for (final item in items) {
      (groups[item.group] ??= []).add(item);
    }
    return CustomScrollView(primary: primary, slivers: [
      for (final MapEntry(key: name, value: group) in groups.entries) ...[
        if (name != null)
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14, 14, 14, 0),
              child: Text(name, style: const TextStyle(fontWeight: FontWeight.w600)),
            ),
          ),
        SliverPadding(
          padding: const EdgeInsets.all(10),
          sliver: SliverGrid.builder(
            gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
              maxCrossAxisExtent: 150,
              mainAxisExtent: group.first.label.isEmpty ? 120 : 158,
              crossAxisSpacing: 8,
              mainAxisSpacing: 8,
            ),
            itemCount: group.length,
            itemBuilder: (context, i) => _tile(group[i]),
          ),
        ),
      ],
    ]);
  }

  Widget _tile(PreviewItem<T> item) {
    final selected = isSelected?.call(item.value) ?? false;
    return Semantics(
      key: ValueKey(item.value),
      button: true,
      selected: selected,
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: () => onPick(item.value),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Expanded(
            child: Container(
              clipBehavior: Clip.antiAlias,
              decoration: BoxDecoration(borderRadius: BorderRadius.circular(10), color: raised),
              foregroundDecoration: BoxDecoration(
                borderRadius: BorderRadius.circular(10),
                border: selected ? Border.all(color: accent, width: 3) : null,
              ),
              child: GenomeImage(
                  renderer: renderer, genome: item.genome, base: base, original: original, queued: true),
            ),
          ),
          if (item.label.isNotEmpty)
            SizedBox(
              height: 38,
              child: Center(
                child: Text(item.label,
                    maxLines: 2,
                    textAlign: TextAlign.center,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 13, height: 1.15, color: selected ? accent : null)),
              ),
            ),
        ]),
      ),
    );
  }
}

/// A full page of previews. Pops with the chosen value.
class PreviewPage<T> extends StatefulWidget {
  const PreviewPage({
    super.key,
    required this.title,
    required this.renderer,
    required this.base,
    required this.original,
    required this.make,
    this.isSelected,
    this.canShuffle = false,
  });

  final String title;
  final Renderer renderer;
  final ui.Image base, original;

  /// Builds the choices: once, and again on each shuffle.
  final List<PreviewItem<T>> Function() make;
  final bool Function(T)? isSelected;
  final bool canShuffle;

  @override
  State<PreviewPage<T>> createState() => _PreviewPageState<T>();
}

class _PreviewPageState<T> extends State<PreviewPage<T>> {
  late List<PreviewItem<T>> _items = widget.make();

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
          title: Text(widget.title, overflow: TextOverflow.ellipsis),
          actions: [
            if (widget.canShuffle)
              Padding(
                padding: const EdgeInsets.only(right: 12),
                child: FilledButton.tonalIcon(
                  onPressed: () => setState(() => _items = widget.make()),
                  icon: const Icon(Icons.casino_outlined, size: 20),
                  label: const Text('Show others'),
                ),
              ),
          ],
        ),
        body: SafeArea(
          child: PreviewGrid<T>(
            renderer: widget.renderer,
            base: widget.base,
            original: widget.original,
            items: _items,
            isSelected: widget.isSelected,
            onPick: (v) => Navigator.pop(context, v),
          ),
        ),
      );
}
