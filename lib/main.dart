import 'package:material_ui/material_ui.dart';

import 'session.dart';
import 'ui/explore_page.dart';
import 'ui/theme.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  final session = Session();
  runApp(MutagenApp(session: session));
  session.start();
}

class MutagenApp extends StatelessWidget {
  const MutagenApp({super.key, required this.session});

  final Session session;

  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'Mutagen',
        debugShowCheckedModeBanner: false,
        theme: appTheme(),
        home: ExplorePage(session: session),
      );
}
