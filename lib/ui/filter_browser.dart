import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import '../engine/filter.dart';
import '../engine/filters.g.dart';
import '../engine/genome.dart';
import '../session.dart';
import 'previews.dart';
import 'theme.dart';

/// Every filter, each shown on the picture that [genome] makes, with a search
/// and a row of categories.
class FilterBrowser extends StatefulWidget {
  const FilterBrowser({super.key, required this.session, required this.genome, required this.onPick});

  final Session session;
  final Genome genome;
  final ValueChanged<FilterSpec> onPick;

  @override
  State<FilterBrowser> createState() => _FilterBrowserState();
}

class _FilterBrowserState extends State<FilterBrowser> {
  // Each preview keeps the same genome object, so scrolling doesn't redraw it.
  static final _all = [
    for (final f in allFilters) PreviewItem(f, Genome([Gene(filterId: f.id, seed: 7)]), f.name),
  ];
  static final _words = {
    for (final f in allFilters)
      f: '${f.name} ${f.category} ${f.params.map((p) => '${p.name} ${p.choices.join(' ')}').join(' ')}'
          .toLowerCase(),
  };

  final _search = TextEditingController();
  bool _searching = false;
  String? _category;

  /// The picture so far, small. Previews are drawn over it.
  ui.Image? _base, _original;

  @override
  void initState() {
    super.initState();
    _draw();
  }

  @override
  void didUpdateWidget(FilterBrowser old) {
    super.didUpdateWidget(old);
    if (!identical(old.genome, widget.genome) || !(_original?.isCloneOf(widget.session.thumb) ?? true)) _draw();
  }

  Future<void> _draw() async {
    final genome = widget.genome, original = widget.session.thumb.clone();
    final img = await widget.session.renderer.render(genome, original);
    if (!mounted || !identical(genome, widget.genome)) {
      img.dispose();
      original.dispose();
      return;
    }
    final old = [_base, _original];
    setState(() {
      _base = img;
      _original = original;
    });
    // The tiles hold on to the old picture until they have been rebuilt.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      for (final i in old) {
        i?.dispose();
      }
    });
  }

  @override
  void dispose() {
    _base?.dispose();
    _original?.dispose();
    _search.dispose();
    super.dispose();
  }

  void _toggleSearch() => setState(() {
        _searching = !_searching;
        _search.clear();
      });

  @override
  Widget build(BuildContext context) {
    final words = _search.text.toLowerCase().split(' ').where((w) => w.isNotEmpty);
    final shown = [
      for (final item in _all)
        if ((_searching || _category == null || item.value.category == _category) &&
            words.every(_words[item.value]!.contains))
          item,
    ];
    return Column(children: [
      SizedBox(
        height: 52,
        child: Row(children: [
          const SizedBox(width: 4),
          IconButton(
            onPressed: _toggleSearch,
            icon: Icon(_searching ? Icons.arrow_back : Icons.search),
            tooltip: _searching ? 'Close search' : 'Search filters',
          ),
          Expanded(child: _searching ? _field() : _chips()),
        ]),
      ),
      Expanded(
        child: _base == null
            ? const SizedBox()
            : shown.isEmpty
                ? const Center(child: Text('No filter matches that search.', style: TextStyle(color: inkSoft)))
                : PreviewGrid<FilterSpec>(
                    // Start from the top whenever the list changes.
                    key: ValueKey((_searching, _category, _search.text)),
                    renderer: widget.session.renderer,
                    base: _base!,
                    original: _original!,
                    items: shown,
                    onPick: widget.onPick,
                  ),
      ),
    ]);
  }

  Widget _field() => Padding(
        padding: const EdgeInsets.only(right: 12),
        child: TextField(
          controller: _search,
          autofocus: true,
          onChanged: (_) => setState(() {}),
          decoration: InputDecoration(
            hintText: 'Search ${allFilters.length} filters',
            isDense: true,
            filled: true,
            fillColor: raised,
            contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 11),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(24), borderSide: BorderSide.none),
          ),
        ),
      );

  Widget _chips() => ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.only(right: 12),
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
      );
}
