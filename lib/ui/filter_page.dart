import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../engine/blend.dart';
import '../engine/filter.dart';
import '../engine/filters.g.dart';
import '../engine/genome.dart';
import '../engine/layer_image.dart';
import '../scope.dart';
import '../session.dart';
import 'controls.dart';
import 'gallery.dart';
import 'image_crop_page.dart';
import 'palette_page.dart';
import 'scope_view.dart';
import 'theme.dart';
import 'zoom_view.dart';

/// Every setting of one filter, beside the picture. Pops with the new filters,
/// or null if nothing should change.
class FilterPage extends StatefulWidget {
  const FilterPage({super.key, required this.scope, required this.genome, required this.index, this.isNew = false});

  final LayerScope scope;

  /// All the filters there, including the one at [index] that is being set.
  final Genome genome;
  final int index;

  /// Whether it is only being tried, and so would vanish on Cancel.
  final bool isNew;

  @override
  State<FilterPage> createState() => _FilterPageState();
}

typedef _Option = ({Gene gene, String label, String? group});

enum _Tab {
  settings('Settings'),
  blend('Blend'),
  area('Area');

  const _Tab(this.label);
  final String label;
}

class _FilterPageState extends State<FilterPage> {
  late Genome _g = widget.genome;
  late final _name = TextEditingController(text: _gene.title);
  LayerScope get _scope => widget.scope;
  Session get _session => _scope.session;
  final _rng = math.Random();
  _Tab _tab = _Tab.settings;

  int get _i => widget.index;
  Gene get _gene => _g.genes[_i];

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  void _set(Gene g) => setState(() => _g = _g.replace(_i, g));

  void _done() => Navigator.pop(context, widget.isNew || !identical(_g, widget.genome) ? _g : null);

  /// Opens a gallery of different versions of the filter, each drawn as the
  /// whole picture would come out with it.
  Future<void> _browse(String title, List<_Option> options) async {
    final session = _session, g = _g, now = _gene;
    // The filters before this one stay the same, so they are drawn only once,
    // unless some are behind the picture and can't be drawn into it yet.
    final once = g.behind == 0;
    final before = once ? _scope.alone(g.copyWith(genes: g.genes.sublist(0, _i))) : Genome();
    final after = g.genes.sublist(_i + 1), start = _scope.isLayer ? Start.layer : Start.below;
    Genome drawn(Gene v) => once ? Genome([v, ...after], 0, start) : _scope.alone(g.replace(_i, v));
    final items = [
      for (final o in options)
        PreviewItem(o.gene, drawn(o.gene.copyWith(enabled: true)), o.label, group: o.group),
    ];
    final gene = await Navigator.push(
      context,
      MaterialPageRoute<Gene>(builder: (context) {
        void use(Gene v) => Navigator.pop(context, v);
        return Scaffold(
          appBar: AppBar(title: Text(title, overflow: TextOverflow.ellipsis), actions: [
            ListenableBuilder(
              listenable: session,
              builder: (_, _) => ViewButton(
                  view: session.choiceView, onView: (v) => session.change(() => session.choiceView = v)),
            ),
            const SizedBox(width: 4),
          ]),
          body: SafeArea(
            child: ListenableBuilder(
              listenable: session,
              builder: (context, _) => Gallery<Gene>(
                session: session,
                genome: before,
                items: items,
                view: session.choiceView,
                isSelected: (v) => identical(v, now),
                onPick: use,
                actions: (v) => [
                  FilledButton.icon(
                      onPressed: () => use(v), icon: const Icon(Icons.check, size: 20), label: const Text('Use this')),
                ],
                onEnter: use,
                onFullScreen: (v) =>
                    showFullScreen(context, session, _scope.shown(g.replace(_i, v.copyWith(enabled: true)))),
              ),
            ),
          ),
        );
      }),
    );
    if (gene == null || !mounted) return;
    _set(gene);
    // Picking Custom means wanting to choose the colors.
    final i = gene.spec.params.indexWhere((p) => p.kind == ParamKind.palette);
    if (i >= 0 && gene.values[i] == customPalette && now.values[i] != customPalette) await _editPalette(i);
  }

  /// Opens the colors of the palette in use, and makes them the custom one.
  Future<void> _editPalette(int i) async {
    final g = _g, gene = _gene;
    Gene custom(List<ColorStop> c) => gene.copyWith(colors: c).withValue(i, customPalette.toDouble());
    final colors = await Navigator.push(
      context,
      MaterialPageRoute<List<ColorStop>>(
        builder: (_) => PalettePage(
          session: _session,
          colors: gene.stops,
          draw: (c) => _scope.shown(g.replace(_i, custom(c).copyWith(enabled: true))),
        ),
      ),
    );
    if (colors != null && mounted) _set(custom(colors));
  }

  /// A choice among [options], where [make] gives the gene with one chosen.
  Widget _choice<T extends Enum>(String label, List<T> options, T now, String Function(T) name, Gene Function(T) make,
          {String Function(T)? group}) =>
      OptionPicker(
        label: label,
        options: [for (final o in options) name(o)],
        index: options.indexOf(now),
        onChanged: (i) => _set(make(options[i])),
        onBrowse: () => _browse(label, [
          for (final o in options)
            (gene: o == now ? _gene : make(o), label: name(o), group: group?.call(o)),
        ]),
      );

  Widget _fraction(String label, double v, Gene Function(double) make) => LabeledSlider(
        label: label,
        valueText: '${(v * 100).round()}%',
        value: v,
        onStart: () {},
        onChanged: (t) => _set(make(t)),
      );

  Widget _switch(String title, bool value, ValueChanged<bool> set, {String? help}) => SwitchListTile(
        dense: true,
        title: Text(title, style: const TextStyle(fontSize: 14)),
        subtitle: help == null ? null : Text(help, style: const TextStyle(fontSize: 13, color: inkSoft)),
        value: value,
        onChanged: set,
      );

  Future<void> _crop(Gene gene, LayerImage image) async {
    final crop = await Navigator.push(
      context,
      MaterialPageRoute<Rect>(
          builder: (_) => ImageCropPage(image: image, crop: gene.crop, canvasAspect: _session.aspect)),
    );
    if (crop != null && mounted) _set(gene.withCrop(crop));
  }

  List<Widget> _settings() {
    final gene = _gene, spec = gene.spec;
    if (gene.group case final group?) return _group(gene, group);
    return [
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8),
        child: Wrap(children: [
          if (gene.image case final image?)
            TextButton.icon(
                onPressed: () => _crop(gene, image), icon: const Icon(Icons.crop), label: const Text('Crop')),
          if (gene.image == null && spec.params.isNotEmpty)
            TextButton.icon(
                onPressed: () => _set(gene.randomized(_rng)),
                icon: const Icon(Icons.casino_outlined),
                label: const Text('Randomize')),
          if (spec.seeded)
            TextButton.icon(
                onPressed: () => _set(gene.copyWith(seed: _rng.nextInt(1000).toDouble())),
                icon: const Icon(Icons.grain),
                label: const Text('New pattern')),
        ]),
      ),
      if (spec.params.isEmpty)
        const Padding(
          padding: EdgeInsets.all(16),
          child: Text('This filter has no settings of its own.', style: TextStyle(color: inkSoft)),
        ),
      // An image's last settings are its crop, which has its own screen.
      for (final (i, p) in spec.params.indexed.take(gene.image == null ? spec.params.length : imageCrop)) ...[
        ParamControl(
          spec: p,
          value: gene.values[i],
          stretch: _session.sliderRange.stretch,
          onStart: () {},
          onChanged: (v) => _set(gene.withValue(i, v)),
          onBrowse: () => _browse(p.name, [
            for (final (k, c) in p.choices.indexed)
              (gene: k == gene.values[i] ? gene : gene.withValue(i, k.toDouble()), label: c, group: null),
          ]),
        ),
        if (p.kind == ParamKind.palette)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 8, 4),
            child: Row(children: [
              Expanded(child: PaletteBar(stops: gene.stops)),
              const SizedBox(width: 4),
              TextButton.icon(
                  onPressed: () => _editPalette(i),
                  icon: const Icon(Icons.palette_outlined),
                  label: Text(gene.values[i] == customPalette ? 'Edit colors' : 'Customize')),
            ]),
          ),
      ],
    ];
  }

  List<Widget> _group(Gene gene, Genome group) => [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
          child: TextField(
            controller: _name,
            maxLength: 40,
            decoration: const InputDecoration(labelText: 'Name', counterText: '', border: OutlineInputBorder()),
            onChanged: (v) => _set(gene.copyWith(name: v.trim().isEmpty ? 'Group' : v.trim())),
          ),
        ),
        RadioGroup<Start>(
          groupValue: group.start,
          onChanged: (v) => _set(gene.copyWith(group: group.copyWith(start: v))),
          child: Column(children: [
            for (final (start, title, help) in const [
              (Start.empty, 'Start empty', 'A layer of its own'),
              (Start.picture, 'Start with the picture', 'A layer with the picture you opened on it'),
              (Start.below, 'Start with everything below', 'Its filters change what is already there'),
            ])
              RadioListTile(
                value: start,
                title: Text(title, style: const TextStyle(fontSize: 14)),
                subtitle: Text(help, style: const TextStyle(fontSize: 13, color: inkSoft)),
              ),
          ]),
        ),
      ];

  List<Widget> _blend() {
    final gene = _gene;
    return [
      _choice('Blend mode', blendsByGroup, gene.blend, (b) => b.label, (b) => gene.copyWith(blend: b),
          group: (b) => b.group),
      _fraction('Opacity', gene.opacity, (v) => gene.copyWith(opacity: v)),
      _choice('Changes', AffectKind.values, gene.affects, (a) => a.label, (a) => gene.copyWith(affects: a)),
      if (!gene.isLayer && (_i > 0 || _g.behind > 0 || _scope.isGroup))
        _switch('Start from the original picture', gene.fromOriginal, (v) => _set(gene.copyWith(fromOriginal: v)),
            help: 'Then blend over the filters before it'),
      if (gene.spec.isGenerator && !gene.isLayer && _i >= _g.behind && !_scope.isLayer)
        _switch('Fill see-through parts', gene.fills, (v) => _set(gene.copyWith(fills: v)),
            help: 'Otherwise it keeps the shape of what is below'),
      if (_g.behind > 0 && _i >= _g.behind)
        _switch('Include the layers behind', gene.includesBehind, (v) => _set(gene.copyWith(includesBehind: v)),
            help: 'Otherwise it only changes the picture'),
    ];
  }

  List<Widget> _area() {
    final gene = _gene, mask = gene.mask;
    return [
      _choice('Where', MaskKind.values, mask, (m) => m.label, (m) => gene.copyWith(mask: m)),
      if (mask != MaskKind.none) ...[
        _fraction('Position', gene.maskPosition, (v) => gene.copyWith(maskPosition: v)),
        _fraction('Edge softness', gene.maskSoftness, (v) => gene.copyWith(maskSoftness: v)),
        if (mask.scaled)
          ParamControl(
            spec: maskScaleSpec,
            value: gene.maskScale,
            stretch: _session.sliderRange.stretch,
            onStart: () {},
            onChanged: (v) => _set(gene.copyWith(maskScale: v)),
          ),
        if (mask.hasAngle)
          LabeledSlider(
            label: 'Angle',
            valueText: '${gene.maskAngle.round()}°',
            value: gene.maskAngle / 360,
            onStart: () {},
            onChanged: (t) => _set(gene.copyWith(maskAngle: t * 360)),
          ),
        _switch('Swap inside and outside', gene.maskInvert, (v) => _set(gene.copyWith(maskInvert: v))),
        if (mask.seeded && !gene.spec.seeded)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                  onPressed: () => _set(gene.copyWith(seed: _rng.nextInt(1000).toDouble())),
                  icon: const Icon(Icons.grain),
                  label: const Text('New pattern')),
            ),
          ),
      ],
    ];
  }

  @override
  Widget build(BuildContext context) {
    final preview = ListenableBuilder(
        listenable: _session, builder: (_, _) => ScopePicture(scope: _scope, genome: _g));
    final controls = Material(
      color: panel,
      child: Column(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 10, 12, 4),
          child: SizedBox(
            width: double.infinity,
            child: SegmentedButton<_Tab>(
              segments: [for (final t in _Tab.values) ButtonSegment(value: t, label: Text(t.label))],
              selected: {_tab},
              showSelectedIcon: false,
              onSelectionChanged: (v) => setState(() => _tab = v.first),
            ),
          ),
        ),
        Expanded(
          child: ListView(
            key: ValueKey(_tab),
            padding: const EdgeInsets.only(top: 4, bottom: 24),
            children: switch (_tab) {
              _Tab.settings => _settings(),
              _Tab.blend => _blend(),
              _Tab.area => _area(),
            },
          ),
        ),
      ]),
    );
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
            onPressed: () => Navigator.pop(context), icon: const Icon(Icons.close), tooltip: 'Cancel'),
        titleSpacing: 0,
        title: Text(_gene.title, overflow: TextOverflow.ellipsis),
        actions: [
          if (!widget.isNew || _gene.spec.params.isNotEmpty)
            PopupMenuButton<VoidCallback>(
              tooltip: 'More',
              onSelected: (act) => act(),
              itemBuilder: (_) => [
                if (_gene.spec.params.isNotEmpty)
                  menuItem(Icons.restart_alt, 'Reset settings',
                      () => _set(_gene.copyWith(values: [for (final p in _gene.spec.params) p.def]))),
                if (!widget.isNew) ...[
                  _gene.enabled
                      ? menuItem(Icons.visibility_off, 'Hide', () => _set(_gene.copyWith(enabled: false)))
                      : menuItem(Icons.visibility, 'Show', () => _set(_gene.copyWith(enabled: true))),
                  menuItem(Icons.delete_outline, 'Remove',
                      () => Navigator.pop(context, widget.genome.removeAt(_i))),
                ],
              ],
            ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: FilledButton(onPressed: _done, child: Text(widget.isNew ? 'Add' : 'Done')),
          ),
        ],
      ),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, box) => box.maxWidth >= 800
              ? Row(children: [
                  Expanded(child: Padding(padding: const EdgeInsets.all(16), child: preview)),
                  SizedBox(width: 400, child: controls),
                ])
              : Column(children: [
                  SizedBox(height: box.maxHeight * 0.48, width: double.infinity, child: preview),
                  Expanded(child: controls),
                ]),
        ),
      ),
    );
  }
}
