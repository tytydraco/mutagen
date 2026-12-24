import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mutagen/engine/filters.g.dart';
import 'package:mutagen/session.dart';
import 'package:mutagen/ui/explore_page.dart';
import 'package:mutagen/ui/theme.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('the list fills the screen, and the carousel loops', (tester) async {
    tester.view
      ..physicalSize = const Size(412, 860)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues({});
    final s = Session(rng: Random(5));
    // GPU work needs real time, and previews wait for frames.
    Future<void> settle([int turns = 25]) async {
      for (var i = 0; i < turns; i++) {
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 10)));
        await tester.pump(const Duration(milliseconds: 40));
      }
    }

    await tester.runAsync(() async => s.openBlank(900, 1200).ignore());
    await settle(5);
    await tester.pumpWidget(MaterialApp(theme: appTheme(), home: ExplorePage(session: s)));
    await tester.tap(find.text('All ${allFilters.length}'));
    await settle();
    expect(s.view, HomeView.grid);
    final first = find.text(allFilters.first.name);
    double tabs() => tester.getTopLeft(find.text('Mutations')).dy;
    expect(tabs(), greaterThan(300));
    expect(tester.getTopLeft(first).dy, greaterThan(tabs()));

    // Scrolling the list first moves the picture away, then the list.
    await tester.drag(first, const Offset(0, -900));
    await settle();
    expect(tabs(), lessThan(40));
    expect(find.text('Mutagen'), findsNothing);
    expect(first, findsNothing);
    await tester.tap(find.byTooltip('Back to the picture'));
    await settle();
    expect(tabs(), greaterThan(300));

    // Search makes room for its results.
    await tester.tap(find.byTooltip('Search filters'));
    await settle();
    expect(tabs(), lessThan(40));
    await tester.tap(find.byTooltip('Close search'));
    await settle(5);

    await tester.tap(find.text('Carousel'));
    await settle();
    final count = allFilters.length;
    expect(find.textContaining(', 1 of $count'), findsOneWidget);
    await tester.drag(find.byType(PageView), const Offset(200, 0));
    await settle();
    expect(find.textContaining(', $count of $count'), findsOneWidget, reason: 'before the first is the last');
    expect(find.text(allFilters.last.name), findsOneWidget);
    await tester.drag(find.byType(PageView), const Offset(-200, 0));
    await settle();
    expect(find.textContaining(', 1 of $count'), findsOneWidget);
    // A hard swipe passes several, and still stops on one.
    await tester.fling(find.byType(PageView), const Offset(-300, 0), 4000);
    await settle(60);
    final page = tester.widget<PageView>(find.byType(PageView)).controller!.page!;
    expect(page, closeTo(page.roundToDouble(), 0.01));
    expect((page.round() - 1) % count, greaterThan(1));

    await tester.tap(find.text('Use'));
    await settle();
    expect(s.current.genome.genes.single.filterId, allFilters[page.round() % count].id);
    expect(s.variations, isEmpty, reason: 'not drawn until they are looked at');
    await tester.tap(find.byTooltip('Back a generation'));
    await settle();
    expect(s.current.genome.genes, isEmpty);
    await tester.tap(find.text('Mutations'));
    await settle(5);
    expect(s.variations, isNotEmpty);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
    s.dispose();
    await settle(3);
  });
}
