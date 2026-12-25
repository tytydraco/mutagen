import 'package:material_ui/material_ui.dart';

import '../engine/filter.dart';
import 'color_field.dart';
import 'theme.dart';

/// A labelled slider that reports live values and when a drag starts and ends.
class LabeledSlider extends StatelessWidget {
  const LabeledSlider({
    super.key,
    required this.label,
    required this.valueText,
    required this.value,
    required this.onStart,
    required this.onChanged,
    this.onReset,
    this.divisions,
    this.rainbow = false,
    this.usualEnd,
    this.isUnusual = false,
  });

  final String label, valueText;
  final double value;
  final VoidCallback onStart;
  final ValueChanged<double> onChanged;
  final VoidCallback? onReset;
  final int? divisions;
  final bool rainbow;

  /// Where the usual range ends, if the slider goes on past it.
  final double? usualEnd;

  /// Whether the value is outside the usual range.
  final bool isUnusual;

  @override
  Widget build(BuildContext context) {
    Widget slider = Slider(
      value: value.clamp(0, 1),
      secondaryTrackValue: usualEnd?.clamp(0, 1),
      divisions: divisions,
      onChangeStart: (_) => onStart(),
      onChanged: onChanged,
      semanticFormatterCallback: (_) => '$label $valueText',
    );
    if (rainbow) {
      slider = Stack(alignment: Alignment.center, children: [
        Container(
          height: 6,
          margin: const EdgeInsets.symmetric(horizontal: 24),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(3),
            gradient: LinearGradient(colors: [
              for (var h = 0; h <= 360; h += 60) HSVColor.fromAHSV(1, h % 360, .8, 1).toColor(),
            ]),
          ),
        ),
        SliderTheme(
          data: SliderTheme.of(context).copyWith(
            activeTrackColor: Colors.transparent,
            inactiveTrackColor: Colors.transparent,
            thumbColor: HSVColor.fromAHSV(1, value.clamp(0, 1) * 360 % 360, .8, 1).toColor(),
          ),
          child: slider,
        ),
      ]);
    }
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 6, 16, 0),
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onDoubleTap: onReset,
          child: Row(children: [
            Expanded(child: Text(label, style: const TextStyle(fontSize: 14))),
            Text(valueText,
                style: TextStyle(
                    fontSize: 14,
                    color: isUnusual ? accent : inkSoft,
                    fontFeatures: const [FontFeature.tabularFigures()])),
          ]),
        ),
      ),
      SizedBox(height: 40, child: slider),
    ]);
  }
}

/// Steps through a list with arrows, or opens the whole list with [onBrowse].
/// The arrows make it quick to try every blend mode in turn.
class OptionPicker extends StatelessWidget {
  const OptionPicker({
    super.key,
    required this.label,
    required this.options,
    required this.index,
    required this.onChanged,
    required this.onBrowse,
  });

  final String label;
  final List<String> options;
  final int index;
  final ValueChanged<int> onChanged;
  final VoidCallback onBrowse;

  @override
  Widget build(BuildContext context) {
    void step(int d) => onChanged((index + d) % options.length);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 4, 4),
      child: Row(children: [
        Expanded(child: Text(label, style: const TextStyle(fontSize: 14))),
        IconButton(
            onPressed: () => step(-1), icon: const Icon(Icons.chevron_left), tooltip: 'Previous ${label.toLowerCase()}'),
        TextButton(
          style: TextButton.styleFrom(
              backgroundColor: const Color(0xFF3C3C3C), foregroundColor: ink, minimumSize: const Size(140, 40)),
          onPressed: onBrowse,
          child: Text(options[index.clamp(0, options.length - 1)]),
        ),
        IconButton(
            onPressed: () => step(1), icon: const Icon(Icons.chevron_right), tooltip: 'Next ${label.toLowerCase()}'),
      ]),
    );
  }
}

/// The right control for one filter setting.
class ParamControl extends StatelessWidget {
  const ParamControl({
    super.key,
    required this.spec,
    required this.value,
    required this.onStart,
    required this.onChanged,
    this.onBrowse,
    this.stretch = 1,
  });

  final ParamSpec spec;
  final double value;
  final VoidCallback onStart;
  final ValueChanged<double> onChanged;

  /// Needed for a choice.
  final VoidCallback? onBrowse;

  /// How many times its usual range the slider covers, where that is possible.
  final double stretch;

  @override
  Widget build(BuildContext context) {
    void set(double v) {
      onStart();
      onChanged(v);
    }

    if (spec.isChoice) {
      return OptionPicker(
        label: spec.name,
        options: spec.choices,
        index: value.round(),
        onChanged: (i) => set(i.toDouble()),
        onBrowse: onBrowse!,
      );
    }
    if (spec.kind == ParamKind.color) {
      return ColorField(
        label: spec.name,
        color: 0xFF000000 | value.round(),
        withOpacity: false,
        onChanged: (c) => set((c & 0xFFFFFF).toDouble()),
      );
    }
    final range = spec.stretched(stretch);
    return LabeledSlider(
      label: spec.name,
      valueText: spec.format(value),
      value: range.toSlider(value),
      rainbow: spec.kind == ParamKind.hue,
      divisions: spec.kind == ParamKind.whole ? (range.max - range.min).round() : null,
      usualEnd: range.max > spec.max ? range.toSlider(spec.max) : null,
      isUnusual: !spec.isUsual(value),
      onStart: onStart,
      onChanged: (t) => onChanged(range.fromSlider(t)),
      onReset: () => set(spec.def),
    );
  }
}

/// A line of a menu whose values are what to do.
PopupMenuItem<VoidCallback> menuItem(IconData icon, String text, VoidCallback act, {bool enabled = true}) =>
    PopupMenuItem(
      value: act,
      enabled: enabled,
      child: Row(children: [
        Icon(icon, size: 20),
        const SizedBox(width: 12),
        Flexible(child: Text(text, maxLines: 1, overflow: TextOverflow.ellipsis)),
      ]),
    );
