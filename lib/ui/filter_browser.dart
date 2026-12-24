import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import '../engine/filter.dart';
import '../engine/filters.g.dart';
import '../engine/genome.dart';
import '../session.dart';
import 'filter_carousel.dart';
import 'previews.dart';
import 'theme.dart';

/// The seed that previews use. Added filters start with it too, so that they
/// look the way they did in the list.
const previewSeed = 7.0;

/// Every filter, each shown on the picture that [genome] makes, with a search
/// and a row of categories.
class FilterBrowser extends StatefulWidget {
  const FilterBrowser({
    super.key,
    required this.session,
    required this.genome,
    required this.onPick,
    this.onUse,
    this.carouselButtons = const [],
    this.primary,
    this.onSearch,
  });

  final Session session;
  final Genome genome;
  final ValueChanged<FilterSpec> onPick;

  /// If set, shows a carousel instead of a grid, whose Use button calls this
  /// and whose Tune button calls [onPick].
  final ValueChanged<FilterSpec>? onUse;
  final List<Widget> carouselButtons;

  /// Passed on to the grid's scroll view.
  final bool? primary;

  /// Called when the search opens and will need room.
  final VoidCallback? onSearch;

  @override
  State<FilterBrowser> createState() => _FilterBrowserState();
}

class _FilterBrowserState extends State<FilterBrowser> {
  // Each preview keeps the same genome object, so scrolling doesn't redraw it.
  static final _all = [
    for (final f in allFilters) PreviewItem(f, Genome([Gene(filterId: f.id, seed: previewSeed)]), f.name),
  ];
  static final _words = {
    for (final f in allFilters)
      f: '${f.name} ${f.category} ${f.params.map((p) => '${p.name} ${p.choices.join(' ')}').join(' ')}'
          .toLowerCase(),
  };

  final _search = TextEditingController();
  bool _searching = false;
  String? _category;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _toggleSearch() {
    setState(() {
      _searching = !_searching;
      _search.clear();
    });
    if (_searching) widget.onSearch?.call();
  }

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
        child: shown.isEmpty
            ? const Center(child: Text('No filter matches that search.', style: TextStyle(color: inkSoft)))
            : _PictureSoFar(
                session: widget.session,
                genome: widget.genome,
                source: widget.session.thumb,
                builder: (context, small) => small == null
                    ? const SizedBox()
                    : widget.onUse == null
                        ? _grid(shown, small)
                        : _carousel(shown, small),
              ),
      ),
    ]);
  }

  // Start from the first filter whenever the list changes.
  Key get _listKey => ValueKey((_searching, _category, _search.text));

  Widget _grid(List<PreviewItem<FilterSpec>> shown, _Pictures small) => PreviewGrid<FilterSpec>(
        key: _listKey,
        renderer: widget.session.renderer,
        base: small.base,
        original: small.original,
        items: shown,
        onPick: widget.onPick,
        primary: widget.primary,
      );

  Widget _carousel(List<PreviewItem<FilterSpec>> shown, _Pictures small) => _PictureSoFar(
        session: widget.session,
        genome: widget.genome,
        source: widget.session.work,
        builder: (context, sharp) => FilterCarousel(
          key: _listKey,
          session: widget.session,
          items: shown,
          small: small,
          sharp: sharp,
          onUse: widget.onUse!,
          onTune: widget.onPick,
          leading: widget.carouselButtons,
        ),
      );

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

typedef _Pictures = ({ui.Image base, ui.Image original});

/// Draws [genome] over [source], and rebuilds whenever either changes.
class _PictureSoFar extends StatefulWidget {
  const _PictureSoFar(
      {required this.session, required this.genome, required this.source, required this.builder});

  final Session session;
  final Genome genome;
  final ui.Image source;
  final Widget Function(BuildContext, _Pictures?) builder;

  @override
  State<_PictureSoFar> createState() => _PictureSoFarState();
}

class _PictureSoFarState extends State<_PictureSoFar> {
  _Pictures? _now;
  int _request = 0;

  // Compared with new sources, which the session may dispose at any time.
  late ui.Image _source = widget.source.clone();

  @override
  void initState() {
    super.initState();
    _draw();
  }

  @override
  void didUpdateWidget(_PictureSoFar old) {
    super.didUpdateWidget(old);
    final moved = !_source.isCloneOf(widget.source);
    if (moved) {
      _source.dispose();
      _source = widget.source.clone();
    }
    if (moved || !identical(old.genome, widget.genome)) _draw();
  }

  Future<void> _draw() async {
    final request = ++_request, original = _source.clone();
    final base = await widget.session.renderer.render(widget.genome, original);
    if (!mounted || request != _request) {
      base.dispose();
      original.dispose();
      return;
    }
    final old = _now;
    setState(() => _now = (base: base, original: original));
    // The previews hold on to the old picture until they have been rebuilt.
    WidgetsBinding.instance.addPostFrameCallback((_) => _free(old));
  }

  static void _free(_Pictures? p) {
    p?.base.dispose();
    p?.original.dispose();
  }

  @override
  void dispose() {
    _source.dispose();
    _free(_now);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.builder(context, _now);
}
