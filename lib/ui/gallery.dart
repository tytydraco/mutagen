import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import '../engine/genome.dart';
import '../engine/renderer.dart';
import '../session.dart';
import 'carousel.dart';
import 'images.dart';
import 'theme.dart';

/// Something to choose by its looks: [genome] drawn over the gallery's picture.
class PreviewItem<T> {
  PreviewItem(this.value, this.genome, this.label, {this.group, this.icon, String extraWords = ''})
      : _words = '$label ${group ?? ''} $extraWords'.toLowerCase();

  final T value;

  /// Keep the same object for as long as the item is shown, or it is redrawn.
  final Genome genome;
  final String label;
  final String? group;

  /// Shown instead when there is nothing to draw until it has been picked.
  final IconData? icon;

  // What a search looks through.
  final String _words;
}

/// Switches between the grid and the carousel.
class ViewButton extends StatelessWidget {
  const ViewButton({super.key, required this.view, required this.onView});

  final GalleryView view;
  final ValueChanged<GalleryView> onView;

  @override
  Widget build(BuildContext context) => view == GalleryView.grid
      ? IconButton(
          onPressed: () => onView(GalleryView.carousel),
          icon: const Icon(Icons.view_carousel_outlined),
          tooltip: 'Show as a carousel')
      : IconButton(
          onPressed: () => onView(GalleryView.grid),
          icon: const Icon(Icons.grid_view),
          tooltip: 'Show as a grid');
}

/// Previews to choose from, as a looping carousel or a scrolling grid, with
/// a row to narrow them down when there are enough to need it. Every screen
/// where something is picked by its looks uses this.
class Gallery<T> extends StatefulWidget {
  const Gallery({
    super.key,
    required this.session,
    required this.genome,
    required this.items,
    required this.view,
    required this.onPick,
    required this.actions,
    required this.onEnter,
    required this.onFullScreen,
    this.noun = '',
    this.isSelected,
    this.primary,
    this.onSearch,
    this.firstGroup,
    this.onView,
  });

  final Session session;

  /// The filters already on the picture that the previews are drawn over.
  final Genome genome;
  final List<PreviewItem<T>> items;

  final GalleryView view;

  /// Adds a button to change the view. Leave it out where the page has its own.
  final ValueChanged<GalleryView>? onView;

  /// Called for a tap in the grid.
  final ValueChanged<T> onPick;

  /// The carousel's buttons, and what the Enter key does there.
  final List<Widget> Function(T) actions;
  final ValueChanged<T> onEnter;
  final ValueChanged<T> onFullScreen;

  /// What the items are called, such as "filters".
  final String noun;
  final bool Function(T)? isSelected;

  /// Passed on to the grid's scroll view.
  final bool? primary;

  /// Called when the search opens and will need room.
  final VoidCallback? onSearch;

  /// The group to show at first, instead of all.
  final String? firstGroup;

  @override
  State<Gallery<T>> createState() => _GalleryState<T>();
}

class _GalleryState<T> extends State<Gallery<T>> {
  final _search = TextEditingController();
  final _searchFocus = FocusNode();
  bool _searching = false;
  late String? _group = widget.firstGroup;

  @override
  void didUpdateWidget(Gallery<T> old) {
    super.didUpdateWidget(old);
    if (widget.firstGroup != null && old.firstGroup == null) _group = widget.firstGroup;
  }

  late final _groups = {for (final i in widget.items) ?i.group};

  @override
  void dispose() {
    _search.dispose();
    _searchFocus.dispose();
    super.dispose();
  }

  void _toggleSearch() {
    setState(() {
      _searching = !_searching;
      _search.clear();
    });
    if (!_searching) return;
    // Autofocus would leave the focus with whatever has it.
    _searchFocus.requestFocus();
    widget.onSearch?.call();
  }

  @override
  Widget build(BuildContext context) {
    final words = _search.text.toLowerCase().split(' ').where((w) => w.isNotEmpty);
    final shown = [
      for (final item in widget.items)
        if ((_searching || _group == null || item.group == _group) && words.every(item._words.contains)) item,
    ];
    return Column(children: [
      if (_groups.length > 1)
        SizedBox(
          height: 56,
          child: Row(children: [
            const SizedBox(width: 4),
            IconButton(
              onPressed: _toggleSearch,
              icon: Icon(_searching ? Icons.arrow_back : Icons.search),
              tooltip: _searching ? 'Close search' : 'Search ${widget.noun}'.trimRight(),
            ),
            Expanded(child: _searching ? _field() : _chips()),
            if (widget.onView case final set?) ViewButton(view: widget.view, onView: set),
            const SizedBox(width: 4),
          ]),
        ),
      Expanded(
        child: shown.isEmpty
            ? const Center(child: Text('Nothing matches that search.', style: TextStyle(color: inkSoft)))
            : _PictureSoFar(
                session: widget.session,
                genome: widget.genome,
                source: widget.session.thumb,
                builder: (context, small) => small == null
                    ? const SizedBox()
                    : widget.view == GalleryView.grid
                        ? _grid(shown, small)
                        : _carousel(shown, small),
              ),
      ),
    ]);
  }

  // Start over whenever the list changes.
  Key get _listKey => ValueKey((_searching, _group, _search.text));

  Widget _grid(List<PreviewItem<T>> shown, Pictures small) => _Grid<T>(
        key: _listKey,
        renderer: widget.session.renderer,
        pictures: small,
        items: shown,
        isSelected: widget.isSelected,
        onPick: widget.onPick,
        primary: widget.primary,
      );

  Widget _carousel(List<PreviewItem<T>> shown, Pictures small) => _PictureSoFar(
        session: widget.session,
        genome: widget.genome,
        source: widget.session.work,
        builder: (context, sharp) => Carousel<T>(
          key: _listKey,
          session: widget.session,
          items: shown,
          small: small,
          sharp: sharp,
          isSelected: widget.isSelected,
          actions: widget.actions,
          onEnter: widget.onEnter,
          onFullScreen: widget.onFullScreen,
          // Typing in the search must not lose its place.
          takesFocus: !_searching,
        ),
      );

  Widget _field() => Padding(
        padding: const EdgeInsets.only(right: 12),
        child: TextField(
          controller: _search,
          focusNode: _searchFocus,
          onChanged: (_) => setState(() {}),
          decoration: InputDecoration(
            hintText: 'Search all ${widget.items.length} ${widget.noun}'.trimRight(),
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
          for (final c in [null, ..._groups])
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: ChoiceChip(
                label: Text(c ?? 'All'),
                selected: _group == c,
                showCheckmark: false,
                onSelected: (_) => setState(() => _group = c),
              ),
            ),
        ],
      );
}

/// A scrolling grid of previews, with headings if there are several groups.
class _Grid<T> extends StatelessWidget {
  const _Grid({
    super.key,
    required this.renderer,
    required this.pictures,
    required this.items,
    required this.onPick,
    this.isSelected,
    this.primary,
  });

  final Renderer renderer;
  final Pictures pictures;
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
        if (name != null && groups.length > 1)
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
              mainAxisExtent: 158,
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
              child: item.icon != null
                  ? Icon(item.icon, size: 40, color: accent)
                  : GenomeImage(
                      renderer: renderer,
                      genome: item.genome,
                      base: pictures.base,
                      original: pictures.original,
                      queued: true),
            ),
          ),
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

/// The picture so far, and the picture before any filter.
typedef Pictures = ({ui.Image base, ui.Image original});

/// Draws [genome] over [source], and rebuilds whenever either changes.
class _PictureSoFar extends StatefulWidget {
  const _PictureSoFar(
      {required this.session, required this.genome, required this.source, required this.builder});

  final Session session;
  final Genome genome;
  final ui.Image source;
  final Widget Function(BuildContext, Pictures?) builder;

  @override
  State<_PictureSoFar> createState() => _PictureSoFarState();
}

class _PictureSoFarState extends State<_PictureSoFar> {
  Pictures? _now;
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

  static void _free(Pictures? p) {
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
