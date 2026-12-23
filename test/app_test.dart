import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mutagen/engine/blend.dart';
import 'package:mutagen/engine/genome.dart';
import 'package:mutagen/engine/renderer.dart';
import 'package:mutagen/session.dart';
import 'package:mutagen/ui/theme.dart';
import 'package:mutagen/ui/tune_page.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('evolve, then add, tune, undo and keep', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final s = Session(rng: Random(5));
    // GPU work needs real time, and tiles wait for frames.
    Future<void> settle(bool Function() done) async {
      for (var i = 0; i < 400 && !done(); i++) {
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 10)));
        await tester.pump(const Duration(milliseconds: 20));
      }
      expect(done(), isTrue);
    }

    bool full() => s.variations.isNotEmpty && s.variations.every((v) => v.image != null);
    await tester.runAsync(() async => s.openBlank(1500, 1000).ignore());
    await settle(full);
    final first = s.variations.first;
    s.choose(first).ignore();
    await settle(full);
    expect(s.lineage.map((n) => n.id), [0, 1]);
    expect(s.current.genome, same(first.genome));

    // Every tile differs from its parent.
    final parent = (await tester.runAsync(() => s.renderer.render(s.current.genome, s.thumb)))!;
    final f = (await tester.runAsync(() => Fingerprint.of(parent)))!;
    var different = 0;
    for (final v in s.variations) {
      final d = (await tester.runAsync(() => Fingerprint.of(v.image!)))!.distance(f);
      if (d >= 0.012) different++;
    }
    expect(different, greaterThanOrEqualTo(s.variations.length - 1));

    Genome? kept;
    await tester.pumpWidget(MaterialApp(
      theme: appTheme(),
      home: Builder(
        builder: (context) => TextButton(
          onPressed: () async => kept = await Navigator.push<Genome>(
              context,
              MaterialPageRoute(
                  builder: (_) => TunePage(session: s, genome: Genome([Gene(filterId: 'swirl')])))),
          child: const Text('go'),
        ),
      ),
    ));
    await tester.tap(find.text('go'));
    await tester.pumpAndSettle();
    expect(find.text('Swirl'), findsOneWidget);
    final angle = find.byType(Slider).at(1);
    await tester.drag(angle, const Offset(80, 0));
    await tester.pump();
    expect(find.text('160°'), findsNothing);
    await tester.tap(find.byTooltip('Undo'));
    await tester.pump();
    expect(find.text('160°'), findsOneWidget, reason: 'one undo reverts the whole drag');
    await tester.tap(find.byTooltip('Redo'));
    await tester.pump();

    await tester.tap(find.text('Add filter'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Search filters'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'kaleido');
    await tester.pumpAndSettle();
    await settle(() => find.text('Kaleidoscope').evaluate().isNotEmpty);
    await tester.tap(find.text('Kaleidoscope'));
    await tester.pumpAndSettle();
    // Choose a blend mode from the page of previews.
    await tester.ensureVisible(find.text('Normal').last);
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(TextButton, 'Normal'));
    await settle(() => find.text('Multiply').evaluate().isNotEmpty);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Multiply'));
    await tester.pumpAndSettle();
    expect(find.text('Multiply'), findsWidgets);
    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();
    expect(kept!.genes.map((g) => g.filterId), ['swirl', 'kaleidoscope']);
    expect(kept!.genes.last.blend, BlendKind.multiply);
    expect(kept!.genes.first.values.first, isNot(160));
    expect(tester.takeException(), isNull);
    s.dispose();
  });
}
