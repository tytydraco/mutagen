import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mutagen/ui/color_picker.dart';

void main() {
  testWidgets('a typed color shows even after see-through, and greys keep the hue', (tester) async {
    int? color;
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: ListView(children: [
          ColorPicker(color: 0x00000000, withOpacity: true, onChanged: (c) => color = c),
        ]),
      ),
    ));
    await tester.enterText(find.byType(TextField), '2060C0');
    expect(color, 0xFF2060C0);
    await tester.enterText(find.byType(TextField), '808080');
    await tester.pump();
    expect(color, 0xFF808080);
    expect(find.text('216°'), findsOneWidget);
  });
}
