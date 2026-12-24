import 'package:material_ui/material_ui.dart';

import '../engine/filter.dart';
import '../engine/filters.g.dart';
import '../engine/genome.dart';
import '../session.dart';
import 'gallery.dart';

/// The seed that previews use. Added filters start with it too, so that they
/// look the way they did in the list.
const previewSeed = 7.0;

/// Every filter, each shown on the current picture.
class FilterBrowser extends StatelessWidget {
  const FilterBrowser({
    super.key,
    required this.session,
    required this.onPick,
    required this.onAdd,
    required this.onFullScreen,
    this.primary,
    this.onSearch,
  });

  final Session session;

  /// To set the filter up first, to add it as it is, and to look at it closely.
  final ValueChanged<FilterSpec> onPick, onAdd, onFullScreen;
  final bool? primary;
  final VoidCallback? onSearch;

  static final _items = [
    for (final f in allFilters)
      PreviewItem(f, Genome([Gene(filterId: f.id, seed: previewSeed)]), f.name,
          group: f.category, extraWords: f.params.map((p) => '${p.name} ${p.choices.join(' ')}').join(' ')),
  ];

  @override
  Widget build(BuildContext context) => Gallery<FilterSpec>(
        session: session,
        genome: session.genome,
        items: _items,
        noun: 'filters',
        view: session.view,
        onView: (v) => session.change(() => session.view = v),
        onPick: onPick,
        actions: (f) => [
          FilledButton.tonalIcon(
              onPressed: () => onPick(f), icon: const Icon(Icons.tune, size: 20), label: const Text('Adjust')),
          FilledButton.icon(
              onPressed: () => onAdd(f), icon: const Icon(Icons.add, size: 20), label: const Text('Add')),
        ],
        onEnter: onAdd,
        onFullScreen: onFullScreen,
        primary: primary,
        onSearch: onSearch,
      );
}
