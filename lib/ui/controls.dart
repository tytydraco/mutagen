import 'package:material_ui/material_ui.dart';

import '../engine/filter.dart';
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
  });

  final String label, valueText;
  final double value;
  final VoidCallback onStart;
  final ValueChanged<double> onChanged;
  final VoidCallback? onReset;
  final int? divisions;
  final bool rainbow;

  @override
  Widget build(BuildContext context) {
    Widget slider = Slider(
      value: value.clamp(0, 1),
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
                style: const TextStyle(
                    fontSize: 14, color: inkSoft, fontFeatures: [FontFeature.tabularFigures()])),
          ]),
        ),
      ),
      SizedBox(height: 40, child: slider),
    ]);
  }
}

/// Steps through a list with arrows, or opens it as a menu. The arrows make it
/// quick to try every blend mode in turn.
class OptionPicker extends StatelessWidget {
  const OptionPicker({
    super.key,
    required this.label,
    required this.options,
    required this.index,
    required this.onChanged,
  });

  final String label;
  final List<String> options;
  final int index;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    void step(int d) => onChanged((index + d) % options.length);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 4, 4),
      child: Row(children: [
        Expanded(child: Text(label, style: const TextStyle(fontSize: 14))),
        IconButton(
            onPressed: () => step(-1), icon: const Icon(Icons.chevron_left), tooltip: 'Previous ${label.toLowerCase()}'),
        MenuAnchor(
          menuChildren: [
            for (final (i, o) in options.indexed)
              MenuItemButton(
                onPressed: () => onChanged(i),
                trailingIcon: i == index ? const Icon(Icons.check, size: 18) : null,
                child: Text(o),
              ),
          ],
          builder: (context, menu, _) => TextButton(
            style: TextButton.styleFrom(
                backgroundColor: raised, foregroundColor: ink, minimumSize: const Size(132, 40)),
            onPressed: () => menu.isOpen ? menu.close() : menu.open(),
            child: Text(options[index.clamp(0, options.length - 1)]),
          ),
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
  });

  final ParamSpec spec;
  final double value;
  final VoidCallback onStart;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) {
    void set(double v) {
      onStart();
      onChanged(v);
    }

    if (spec.kind == ParamKind.choice) {
      return OptionPicker(
        label: spec.name,
        options: spec.choices,
        index: value.round(),
        onChanged: (i) => set(i.toDouble()),
      );
    }
    return LabeledSlider(
      label: spec.name,
      valueText: spec.format(value),
      value: spec.toSlider(value),
      rainbow: spec.kind == ParamKind.hue,
      divisions: spec.kind == ParamKind.whole ? (spec.max - spec.min).round() : null,
      onStart: onStart,
      onChanged: (t) => onChanged(spec.fromSlider(t)),
      onReset: () => set(spec.def),
    );
  }
}
