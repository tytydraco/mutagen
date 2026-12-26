import 'package:material_ui/material_ui.dart';

import '../engine/filter.dart';
import '../engine/filters.g.dart';
import '../engine/genome.dart';
import '../scope.dart';
import 'gallery.dart';

/// The seed that previews use. Added filters start with it too, so that they
/// look the way they did in the list.
const previewSeed = 7.0;

/// A filter as it is when added.
Gene newGene(FilterSpec f) => Gene(filterId: f.id, seed: previewSeed, fills: f.isGenerator);

/// Every filter, each shown on the picture or group being worked on.
class FilterBrowser extends StatelessWidget {
  const FilterBrowser({
    super.key,
    required this.scope,
    required this.onPick,
    required this.onAdd,
    required this.onFullScreen,
    this.primary,
    this.onSearch,
  });

  final LayerScope scope;

  /// To set the filter up first, to add it as it is, and to look at it closely.
  final ValueChanged<FilterSpec> onPick, onAdd, onFullScreen;
  final bool? primary;
  final VoidCallback? onSearch;

  /// An image to bring in is the first thing to generate.
  static final _all = [
    ...allFilters.where((f) => !f.isGenerator),
    imageSpec,
    ...allFilters.where((f) => f.isGenerator),
  ];

  static List<PreviewItem<FilterSpec>> _itemsFrom(Start start) => [
    for (final f in _all)
      PreviewItem(f, f == imageSpec ? Genome() : Genome([newGene(f)], 0, start), f.name,
          group: f.category,
          icon: f == imageSpec ? Icons.add_photo_alternate_outlined : null,
          extraWords: f.params.map((p) => '${p.name} ${p.choices.join(' ')}').join(' ')),
  ];

  static final _onPicture = _itemsFrom(Start.below), _onLayer = _itemsFrom(Start.layer);

  @override
  Widget build(BuildContext context) {
    final session = scope.session, isLayer = scope.isLayer;
    final isBlank = scope.genome.genes.isEmpty && (isLayer || (!scope.isGroup && session.isClear));
    return Gallery<FilterSpec>(
        session: session,
        genome: scope.alone(scope.genome),
        items: isLayer ? _onLayer : _onPicture,
        // Nothing else shows where there is nothing yet.
        firstGroup: isBlank ? 'Generate' : null,
        noun: 'filters',
        view: session.view,
        onView: (v) => session.change(() => session.view = v),
        onPick: onPick,
        actions: (f) => [
          if (f == imageSpec)
            FilledButton.icon(
                onPressed: () => onPick(f),
                icon: const Icon(Icons.photo_library_outlined, size: 20),
                label: const Text('Choose an image'))
          else ...[
          FilledButton.tonalIcon(
              onPressed: () => onPick(f), icon: const Icon(Icons.tune, size: 20), label: const Text('Adjust')),
          FilledButton.icon(
              onPressed: () => onAdd(f), icon: const Icon(Icons.add, size: 20), label: const Text('Add')),
          ],
        ],
        onEnter: onAdd,
        onFullScreen: onFullScreen,
        primary: primary,
        onSearch: onSearch,
      );
  }
}
