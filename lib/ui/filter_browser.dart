import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import '../engine/filter.dart';
import '../engine/filters.g.dart';
import '../engine/genome.dart';
import '../engine/renderer.dart';
import 'images.dart';
import 'theme.dart';

/// Every filter, each shown on the picture itself. Pops with the chosen one.
class FilterBrowser extends StatefulWidget {
  const FilterBrowser({super.key, required this.renderer, required this.base});

  final Renderer renderer;
  final ui.Image base;

  @override
  State<FilterBrowser> createState() => _FilterBrowserState();
}

class _FilterBrowserState extends State<FilterBrowser> {
  // Each preview keeps the same genome object, so scrolling doesn't redraw it.
  static final _previews = {for (final f in allFilters) f.id: Genome([Gene(filterId: f.id, seed: 7)])};

  String _query = '';
  String? _category;

  @override
  Widget build(BuildContext context) {
    final words = _query.toLowerCase().split(' ').where((w) => w.isNotEmpty);
    bool matches(FilterSpec f) {
      final text = '${f.name} ${f.category} ${f.params.map((p) => p.name).join(' ')}'.toLowerCase();
      return (_category == null || f.category == _category) && words.every(text.contains);
    }

    final shown = allFilters.where(matches).toList();
    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: Padding(
          padding: const EdgeInsets.only(right: 16),
          child: TextField(
            onChanged: (v) => setState(() => _query = v),
            decoration: InputDecoration(
              hintText: 'Search ${allFilters.length} filters',
              prefixIcon: const Icon(Icons.search),
              isDense: true,
              filled: true,
              fillColor: raised,
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(24), borderSide: BorderSide.none),
            ),
          ),
        ),
      ),
      body: SafeArea(
        child: Column(children: [
          SizedBox(
            height: 52,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              children: [
                for (final c in [null, ...filterCategories])
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: ChoiceChip(
                      label: Text(c ?? 'All'),
                      selected: _category == c,
                      showCheckmark: false,
                      onSelected: (_) => setState(() => _category = c),
                    ),
                  ),
              ],
            ),
          ),
          Expanded(
            child: shown.isEmpty
                ? const Center(child: Text('No filter matches that search.'))
                : GridView.builder(
                    padding: const EdgeInsets.all(12),
                    gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                        maxCrossAxisExtent: 150, mainAxisExtent: 158, crossAxisSpacing: 8, mainAxisSpacing: 8),
                    itemCount: shown.length,
                    itemBuilder: (context, i) => InkWell(
                      key: ValueKey(shown[i].id),
                      borderRadius: BorderRadius.circular(10),
                      onTap: () => Navigator.pop(context, shown[i]),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                        Expanded(
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(10),
                            child: ColoredBox(
                              color: panel,
                              child: GenomeImage(
                                  renderer: widget.renderer,
                                  genome: _previews[shown[i].id]!,
                                  base: widget.base,
                                  queued: true),
                            ),
                          ),
                        ),
                        SizedBox(
                          height: 38,
                          child: Center(
                            child: Text(shown[i].name,
                                maxLines: 2,
                                textAlign: TextAlign.center,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(fontSize: 13, height: 1.15)),
                          ),
                        ),
                      ]),
                    ),
                  ),
          ),
        ]),
      ),
    );
  }
}
