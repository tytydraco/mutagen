import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mutagen/engine/blend.dart';
import 'package:mutagen/engine/filter.dart';
import 'package:mutagen/engine/filters.g.dart';
import 'package:mutagen/engine/genome.dart';
import 'package:mutagen/session.dart';
import 'package:mutagen/ui/carousel.dart';
import 'package:mutagen/ui/color_picker.dart';
import 'package:mutagen/ui/editor_page.dart';
import 'package:mutagen/ui/filter_page.dart';
import 'package:mutagen/ui/layers_page.dart';
import 'package:mutagen/ui/palette_page.dart';
import 'package:mutagen/ui/theme.dart';
import 'package:mutagen/ui/zoom_view.dart';
import 'package:shared_preferences/shared_preferences.dart';

late Session s;

/// GPU work needs real time, and previews wait for frames.
Future<void> settle(WidgetTester tester, [int turns = 25]) async {
  for (var i = 0; i < turns; i++) {
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 10)));
    await tester.pump(const Duration(milliseconds: 40));
  }
}

Future<void> open(WidgetTester tester) async {
  tester.view
    ..physicalSize = const Size(412, 860)
    ..devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  SharedPreferences.setMockInitialValues({});
  s = Session();
  await tester.runAsync(() => s.openBlank(900, 1200));
  await tester.pumpWidget(MaterialApp(theme: appTheme(), home: EditorPage(session: s)));
  await settle(tester);
}

Future<void> close(WidgetTester tester) async {
  expect(tester.takeException(), isNull);
  await tester.pumpWidget(const SizedBox());
  s.dispose();
  await settle(tester, 3);
}

/// The gallery's, not one behind a button on the page below.
final _carousel = find.descendant(of: find.byWidgetPredicate((w) => w is Carousel), matching: find.byType(PageView));

Finder strip(String name) => find.textContaining(RegExp('^\\d+  $name\$'));

void main() {
  testWidgets('try a filter, set it, add it, change it, move it and remove it', (tester) async {
    await open(tester);
    await tester.tap(find.byTooltip('Search filters'));
    await settle(tester);
    expect(tester.widget<EditableText>(find.byType(EditableText)).focusNode.hasFocus, isTrue);
    await tester.enterText(find.byType(TextField), 'swirl tiles');
    await settle(tester);
    await tester.tap(find.text('Swirl tiles').last);
    await settle(tester);
    expect(find.byType(FilterPage), findsOneWidget);
    final before = s.genome;
    await tester.tap(find.text('Randomize'));
    await tester.tap(find.text('Blend'));
    await settle(tester);
    await tester.tap(find.widgetWithText(TextButton, 'Normal'));
    await settle(tester);
    await tester.tap(find.byTooltip('Show as a grid'));
    await settle(tester);
    await tester.tap(find.text('Multiply'));
    await settle(tester);
    expect(s.genome, same(before), reason: 'nothing changes until it is added');
    await tester.tap(find.text('Add'));
    await settle(tester);
    expect(s.genome.genes.single.blend, BlendKind.multiply);
    expect(s.genome.genes.single.values, isNot([for (final p in s.genome.genes.single.spec.params) p.def]));

    await tester.tap(find.byTooltip('Close search'));
    await settle(tester);
    await tester.tap(find.byTooltip('Back to the picture'));
    await settle(tester);
    final other = allFilters.first;
    await tester.tap(find.text(other.name));
    await settle(tester);
    await tester.tap(find.byTooltip('Cancel'));
    await settle(tester);
    expect(s.genome.genes.length, 1);
    await tester.tap(find.text(other.name));
    await settle(tester);
    await tester.tap(find.text('Add'));
    await settle(tester);
    expect(s.genome.genes.length, 2);

    // Hold and drag the first filter past the second.
    final hold = await tester.startGesture(tester.getCenter(strip('Swirl tiles')));
    await tester.pump(const Duration(milliseconds: 700));
    for (var i = 0; i < 10; i++) {
      await hold.moveBy(const Offset(20, 0));
      await tester.pump(const Duration(milliseconds: 20));
    }
    await hold.up();
    await settle(tester);
    expect(s.genome.genes.last.spec.name, 'Swirl tiles');

    await tester.tap(strip('Swirl tiles'));
    await settle(tester);
    await tester.tap(find.byTooltip('More'));
    await settle(tester, 8);
    await tester.tap(find.text('Remove'));
    await settle(tester);
    expect(s.genome.genes.single.filterId, other.id);
    await tester.tap(find.byTooltip('Undo: Remove Swirl tiles'));
    await settle(tester, 5);
    expect(s.genome.genes.length, 2);
    await close(tester);
  });

  testWidgets('pinch zooms, one finger scrolls, and a tap fills the screen', (tester) async {
    await open(tester);
    final view = find.byType(ZoomView);
    final home = tester.getCenter(view);
    double tabs() => tester.getTopLeft(find.byTooltip('Show as a carousel')).dy;
    final low = tabs();

    // Straight up and down, which the page would otherwise take as a scroll.
    final a = await tester.startGesture(home - const Offset(0, 20), pointer: 7);
    final b = await tester.startGesture(home + const Offset(0, 20), pointer: 8);
    for (var i = 0; i < 10; i++) {
      await a.moveBy(const Offset(0, -6));
      await b.moveBy(const Offset(0, 6));
      await tester.pump(const Duration(milliseconds: 16));
    }
    await a.up();
    await b.up();
    await settle(tester, 5);
    expect(find.textContaining('%, show all'), findsOneWidget);
    expect(tabs(), low);
    // Zoomed in, one finger looks around instead of scrolling.
    await tester.drag(view, const Offset(0, -80));
    await settle(tester, 5);
    expect(tabs(), low);
    await tester.tap(find.textContaining('%, show all'));
    await settle(tester, 5);
    expect(find.textContaining('%, show all'), findsNothing);
    await tester.drag(view, const Offset(0, -80));
    await settle(tester, 5);
    expect(tabs(), lessThan(low - 40));

    await tester.tapAt(tester.getCenter(view) + const Offset(0, 20));
    await settle(tester);
    expect(tester.getSize(find.byType(ZoomView).last).height, greaterThan(800));
    await tester.tapAt(const Offset(200, 500));
    await settle(tester);
    expect(tester.getSize(find.byType(ZoomView).last).height, lessThan(400));
    await close(tester);
  });

  testWidgets('the list fills the screen, and the carousel loops', (tester) async {
    await open(tester);
    final first = find.text(allFilters.first.name);
    double tabs() => tester.getTopLeft(find.byTooltip('Show as a carousel')).dy;
    expect(tabs(), greaterThan(300));
    await tester.drag(first, const Offset(0, -900));
    await settle(tester);
    expect(tabs(), lessThan(40));
    expect(first, findsNothing);
    await tester.tap(find.byTooltip('Back to the picture'));
    await settle(tester);
    expect(tabs(), greaterThan(300));

    await tester.tap(find.byTooltip('Show as a carousel'));
    await settle(tester);
    final count = allFilters.length + 1; // and the image
    expect(find.textContaining(', 1 of $count'), findsOneWidget);
    await tester.drag(_carousel, const Offset(200, 0));
    await settle(tester);
    expect(find.textContaining(', $count of $count'), findsOneWidget, reason: 'before the first is the last');
    // A hard swipe passes several, and still stops on one.
    await tester.fling(_carousel, const Offset(-300, 0), 4000);
    await settle(tester, 60);
    final page = tester.widget<PageView>(_carousel).controller!.page!;
    expect(page, closeTo(page.roundToDouble(), 0.01));
    expect(max(1, page.round() % count), inInclusiveRange(2, 60));

    await tester.tap(find.text('Add'));
    await settle(tester);
    expect(s.genome.genes.single.filterId, allFilters[page.round() % count].id);
    await tester.tap(find.byTooltip('Undo: ${s.genome.genes.single.spec.name}'));
    await settle(tester);
    expect(s.genome.genes, isEmpty);
    await tester.tap(find.byTooltip('Show as a grid'));
    await settle(tester, 5);
    await close(tester);
  });

  testWidgets('blend modes, areas and changes have the same carousel', (tester) async {
    await open(tester);
    s.apply(Genome([Gene(filterId: 'invert'), Gene(filterId: 'swirl')]), 'Two');
    await settle(tester, 5);
    await tester.tap(strip('Invert'));
    await settle(tester);

    // Opens at the one in use, and swiping back from the first loops around.
    Future<void> swipeAndUse(String now, int count, String expected) async {
      await tester.tap(find.widgetWithText(TextButton, now));
      await settle(tester);
      expect(find.textContaining('1 of $count, in use'), findsOneWidget);
      await tester.drag(_carousel, const Offset(200, 0));
      await settle(tester);
      expect(find.textContaining('$count of $count'), findsOneWidget);
      await tester.tap(find.text('Use this'));
      await settle(tester);
      expect(find.widgetWithText(TextButton, expected), findsOneWidget);
    }

    await tester.tap(find.text('Blend'));
    await settle(tester, 5);
    await swipeAndUse('Normal', BlendKind.values.length, blendsByGroup.last.label);
    await swipeAndUse('Everything', AffectKind.values.length, AffectKind.values.last.label);
    await tester.tap(find.text('Area'));
    await settle(tester, 5);
    await swipeAndUse('Everywhere', MaskKind.values.length, MaskKind.values.last.label);

    // It comes back to the choice, a category narrows it, and the picture can
    // fill the screen.
    await tester.tap(find.widgetWithText(TextButton, MaskKind.values.last.label));
    await settle(tester);
    final n = MaskKind.values.length;
    expect(find.text('$n of $n, in use'), findsOneWidget);
    await tester.tapAt(tester.getCenter(_carousel));
    await settle(tester);
    expect(find.byTooltip('Close'), findsOneWidget);
    await tester.tap(find.byTooltip('Close'));
    await settle(tester);
    await tester.pageBack();
    await settle(tester);
    await tester.tap(find.text('Blend'));
    await settle(tester, 5);
    await tester.tap(find.widgetWithText(TextButton, blendsByGroup.last.label));
    await settle(tester);
    await tester.tap(find.widgetWithText(ChoiceChip, 'Darken'));
    await settle(tester);
    final darken = blendsByGroup.where((b) => b.group == 'Darken');
    expect(find.text('Darken, 1 of ${darken.length}'), findsOneWidget);
    await tester.tap(find.text('Use this'));
    await settle(tester);
    await tester.tap(find.text('Done'));
    await settle(tester);
    final gene = s.genome.genes.first;
    expect((gene.blend, gene.affects, gene.mask), (darken.first, AffectKind.values.last, MaskKind.values.last));
    expect(s.genome.genes.last.filterId, 'swirl');
    expect(s.view, GalleryView.grid, reason: 'the filter list keeps its own view');

    // Typing a search in the carousel keeps the keyboard.
    await tester.tap(find.byTooltip('Show as a carousel'));
    await settle(tester);
    await tester.tap(find.byTooltip('Search filters'));
    await settle(tester);
    await tester.enterText(find.byType(TextField), 's');
    await settle(tester);
    expect(tester.widget<EditableText>(find.byType(EditableText)).focusNode.hasFocus, isTrue);
    await close(tester);
  });

  testWidgets('blend modes go by with a swipe or the arrows', (tester) async {
    await open(tester);
    s.apply(Genome([Gene(filterId: 'invert')]), 'One');
    await settle(tester, 5);
    await tester.tap(strip('Invert'));
    await settle(tester);
    await tester.tap(find.text('Blend'));
    await settle(tester, 5);
    Finder at(int i) => find.widgetWithText(TextButton, blendsByGroup[i % blendsByGroup.length].label);
    expect(at(0), findsOneWidget);
    await tester.drag(at(0), const Offset(-100, 0));
    await settle(tester);
    expect(at(1), findsOneWidget);
    // Swiping back past the first loops around to the last.
    for (final i in [1, 0]) {
      await tester.drag(at(i), const Offset(100, 0));
      await settle(tester);
    }
    expect(at(-1), findsOneWidget);
    // Arrows can be tapped faster than it moves.
    for (var i = 0; i < 4; i++) {
      await tester.tap(find.byTooltip('Next blend mode'));
      await tester.pump(const Duration(milliseconds: 30));
    }
    await settle(tester);
    expect(at(3), findsOneWidget);
    // A hard swipe passes several.
    await tester.fling(at(3), const Offset(-60, 0), 2500);
    await settle(tester, 60);
    expect(at(3), findsNothing);
    expect(at(4), findsNothing);
    final now = tester.widget<Text>(find.descendant(of: find.byType(PageView).first, matching: find.byType(Text))).data;
    await tester.tap(find.text('Done'));
    await settle(tester);
    expect(s.genome.genes.single.blend.label, now);
    await close(tester);
  });

  testWidgets('the slider range setting lets sliders go further', (tester) async {
    await open(tester);
    final strength = filterById['bloom']!.params[2];
    Slider slider() => tester.widget<Slider>(find.byType(Slider).at(2));
    Gene gene() => s.genome.genes.single;
    Future<void> toTheEnd() async {
      await tester.tap(strip('Bloom'));
      await settle(tester);
      slider().onChanged!(1);
      await settle(tester, 5);
      await tester.tap(find.text('Done'));
      await settle(tester);
    }

    s.apply(Genome([Gene(filterId: 'bloom')]), 'Bloom');
    await settle(tester, 5);
    await toTheEnd();
    expect(gene().values[2], strength.max);

    await tester.tap(find.byTooltip('Menu'));
    await settle(tester, 8);
    await tester.tap(find.text('Settings'));
    await settle(tester);
    await tester.tap(find.text('10×'));
    await settle(tester, 5);
    await tester.pageBack();
    await settle(tester);
    await toTheEnd();
    expect(gene().values[2], closeTo(strength.max * 10, 1e-6));

    // Back to the usual range, the picture keeps what it has.
    s.change(() => s.sliderRange = SliderRange.usual);
    await settle(tester, 5);
    expect(gene().values[2], closeTo(strength.max * 10, 1e-6));
    await tester.tap(strip('Bloom'));
    await settle(tester);
    expect(slider().value, 1);
    expect(find.text(strength.format(strength.max * 10)), findsOneWidget);
    await tester.tap(find.text('Randomize'));
    await settle(tester, 5);
    await tester.tap(find.text('Done'));
    await settle(tester);
    expect(gene().values[2], inInclusiveRange(strength.min, strength.max));
    await close(tester);
  });

  testWidgets('make a custom palette', (tester) async {
    await open(tester);
    s.apply(Genome([Gene(filterId: 'gradient_map')]), 'Map');
    await settle(tester, 5);
    await tester.tap(strip('Gradient map'));
    await settle(tester);

    // Choosing Custom among the presets opens the editor.
    await tester.tap(find.widgetWithText(TextButton, 'Ember'));
    await settle(tester);
    await tester.drag(_carousel, const Offset(200, 0));
    await settle(tester);
    expect(find.text('Custom'), findsOneWidget);
    await tester.tap(find.text('Use this'));
    await settle(tester);
    expect(find.text('Custom palette'), findsOneWidget);
    List<ColorStop> stops() => tester.widget<PaletteBar>(find.byType(PaletteBar).last).stops;
    expect(stops(), paletteStops[0]);

    await tester.enterText(find.byType(TextField), '12ab9F');
    await settle(tester, 3);
    expect(stops().first, (0.0, 0xFF12AB9F));
    await tester.tap(find.text('Add'));
    await settle(tester, 3);
    expect(stops().length, 5);
    expect(stops()[1].$1, closeTo(1 / 6, 1e-6));

    // Drag the new one along the bar, where its neighbor stops it.
    final bar = tester.getRect(find.byType(PaletteBar).last);
    final from = Offset(bar.left + 16 + (bar.width - 32) / 6, bar.center.dy);
    await tester.dragFrom(from, const Offset(300, 0));
    await settle(tester, 3);
    expect(stops()[1].$1, closeTo(1 / 3, 1e-6));
    expect(stops()[2].$1, closeTo(1 / 3, 1e-6));

    // The field of shades takes the touch instead of scrolling the page.
    final field = find.descendant(of: find.byType(ColorPicker), matching: find.byType(RawGestureDetector)).first;
    final top = tester.getTopLeft(find.byType(ColorPicker));
    final corner = tester.getTopRight(field);
    final touch = await tester.startGesture(corner + const Offset(-60, 80));
    await touch.moveTo(corner + const Offset(-1, 40));
    await touch.moveTo(corner + const Offset(20, -5));
    await touch.up();
    await settle(tester, 3);
    expect(tester.getTopLeft(find.byType(ColorPicker)), top);
    final hsv = HSVColor.fromColor(Color(stops()[1].$2));
    expect((hsv.saturation, hsv.value), (1.0, 1.0));

    await tester.tap(find.text('Remove'));
    await settle(tester, 3);
    await tester.tap(find.text('Reverse'));
    await settle(tester, 3);
    expect(stops().last, (1.0, 0xFF12AB9F));
    final made = stops();
    await tester.tap(find.text('Done').last);
    await settle(tester);
    expect(find.text('Edit colors'), findsOneWidget);
    await tester.tap(find.text('Done'));
    await settle(tester);
    expect(s.genome.genes.single.stops, made);
    expect(s.genome.genes.single.values.first, customPalette);
    await close(tester);
  });

  testWidgets('layers go behind the picture, hide, copy and leave', (tester) async {
    await open(tester);
    s.apply(Genome([Gene(filterId: 'cut_shape'), Gene(filterId: 'flat_color')]), 'Two');
    await settle(tester, 5);
    String layers() => [for (final x in s.genome.layers) x?.filterId ?? '*'].join(' ');

    await tester.tap(find.text('Layers'));
    await settle(tester);
    expect(find.byType(LayersPage), findsOneWidget);
    double y(String name) => tester.getCenter(find.text(name).last).dy;
    expect([y('Flat color') < y('Cut out a shape'), y('Cut out a shape') < y('Picture')], [true, true]);

    final handle = find.byIcon(Icons.drag_handle);
    final drag = await tester.startGesture(tester.getCenter(handle.first));
    for (var i = 0; i < 16; i++) {
      await drag.moveBy(const Offset(0, 10));
      await tester.pump(const Duration(milliseconds: 20));
    }
    await drag.up();
    await settle(tester);
    expect(layers(), 'flat_color * cut_shape');

    await tester.tap(find.byTooltip('Hide Flat color'));
    await settle(tester, 5);
    expect(s.genome.genes.first.enabled, isFalse);
    await tester.tap(find.byTooltip('Show Flat color'));
    await settle(tester, 5);
    await tester.tap(find.byTooltip('More for Flat color'));
    await settle(tester);
    await tester.tap(find.text('Duplicate'));
    await settle(tester, 5);
    expect(layers(), 'flat_color flat_color * cut_shape');
    await tester.tap(find.byTooltip('More for Flat color').first);
    await settle(tester, 8);
    await tester.tap(find.text('Remove'));
    await settle(tester, 5);
    expect(layers(), 'flat_color * cut_shape');

    // A layer opens its settings, with an exact color to pick.
    await tester.tap(find.text('Flat color').last);
    await settle(tester);
    await tester.tap(find.widgetWithText(ListTile, 'Color'));
    await settle(tester);
    await tester.enterText(find.byType(TextField), '00FF00');
    await tester.tap(find.text('Use'));
    await settle(tester);
    await tester.tap(find.text('Done'));
    await settle(tester);
    expect(s.genome.genes.first.values.single, 0x00FF00);

    await tester.tap(find.byTooltip('Undo: Change Flat color'));
    await settle(tester, 5);
    expect(s.genome.genes.first.values.single, isNot(0x00FF00));
    await tester.pageBack();
    await settle(tester);

    // A new filter changes everything that is seen, like its preview.
    await tester.tap(find.text(allFilters.first.name).last);
    await settle(tester);
    await tester.tap(find.text('Add'));
    await settle(tester);
    expect(s.genome.genes.last.includesBehind, isTrue);
    await close(tester);
  });

  testWidgets('a group opens in a screen of its own, and closes with undo', (tester) async {
    await open(tester);
    Future<void> tap(Finder f) async {
      await tester.tap(f);
      await settle(tester);
    }

    String layers([Genome? g]) => [
          for (final x in (g ?? s.genome).layers) x?.group == null ? x?.filterId ?? '*' : '(${layers(x!.group!)})',
        ].join(' ');

    s.apply(Genome([Gene(filterId: 'flat_color'), Gene(filterId: 'invert')]), 'Two');
    await settle(tester, 5);
    await tap(find.text('Layers'));
    await tap(find.byTooltip('More for Flat color'));
    await tap(find.text('Put in a new group'));
    expect(layers(), '* (flat_color) invert');
    expect(find.text('Flat color group'), findsWidgets);
    expect(find.text('Group in picture'), findsOneWidget);

    // Only the group is changed by what is added here.
    await tap(find.text(allFilters.first.name).last);
    await tap(find.text('Add'));
    expect(layers(), '* (flat_color ${allFilters.first.id}) invert');

    // Its own settings are for the group as a whole.
    await tap(find.byTooltip('Name, blend and area'));
    await tester.enterText(find.byType(TextField), 'Sky');
    await tap(find.text('Done'));
    expect(s.genome.genes.first.title, 'Sky');
    await tap(find.text('Only this group'));
    expect(s.groupInPicture, isTrue);
    await tap(find.text('Whole picture'));

    // Groups go in groups, and layers come out.
    await tap(find.text('Layers'));
    await tap(find.text('Add layer'));
    await tap(find.text('Empty group'));
    expect(layers(), '* (flat_color ${allFilters.first.id} ()) invert');
    expect(find.text('Group in picture › Sky'), findsOneWidget);
    expect(find.text('Circle'), findsOneWidget, reason: 'shows what can fill it');
    await tap(find.byType(BackButton).last);
    await tap(find.byTooltip('More for Flat color'));
    await tap(find.text('Move into Group 2'));
    expect(layers(), '* (${allFilters.first.id} (flat_color)) invert');
    await tap(find.byTooltip('More for ${allFilters.first.name}'));
    await tap(find.text('Move out of Sky'));
    expect(layers(), '* ((flat_color)) ${allFilters.first.id} invert');

    await tap(find.text('Flatten'));
    await settle(tester, 40);
    expect(layers(), '* (image) ${allFilters.first.id} invert');

    // Back before there was a group, both of its screens close.
    while (s.undoLabel != 'Two') {
      await tester.runAsync(s.undo);
      await settle(tester, 5);
    }
    await settle(tester);
    expect(find.byType(EditorPage, skipOffstage: false), findsOneWidget);
    expect(find.byType(LayersPage), findsOneWidget);
    await close(tester);
  });

  testWidgets('a clear canvas offers what can fill it, and it does', (tester) async {
    await open(tester);
    await tester.runAsync(() => s.openBlank(300, 400, 0x00FFFFFF));
    await settle(tester);
    expect(find.text('Circle'), findsOneWidget);
    await tester.tap(find.text('Circle'));
    await settle(tester);
    await tester.tap(find.text('Add'));
    await settle(tester);
    expect(s.genome.genes.single.fills, isTrue);
    await tester.runAsync(() async {
      final out = await s.renderer.render(s.genome, s.work);
      final pixels = (await out.toByteData())!;
      int alpha(int x, int y) => pixels.getUint8((y * out.width + x) * 4 + 3);
      expect([alpha(0, 0), alpha(150, 200)], [0, 255]);
      out.dispose();
    });
    await close(tester);
  });
}
