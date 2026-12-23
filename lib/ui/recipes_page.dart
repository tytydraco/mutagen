import 'package:material_ui/material_ui.dart';

import '../session.dart';
import 'images.dart';
import 'theme.dart';

/// Saved recipes, each shown on the picture that is open now. Pops with what
/// to do ('use' or 'breed') and the recipe.
class RecipesPage extends StatelessWidget {
  const RecipesPage({super.key, required this.session});

  final Session session;

  void _delete(BuildContext context, Recipe r) {
    final at = session.recipes.indexOf(r);
    session.deleteRecipe(r);
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        persist: false,
        content: Text('Deleted "${r.name}".'),
        action: SnackBarAction(label: 'Undo', onPressed: () => session.restoreRecipe(at, r)),
      ));
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Recipes')),
        body: SafeArea(
          child: ListenableBuilder(
            listenable: session,
            builder: (context, _) => session.recipes.isEmpty
                ? const Center(
                    child: Padding(
                      padding: EdgeInsets.all(32),
                      child: Text(
                        'Nothing saved yet. When you like a result, tap the bookmark on the picture to keep '
                        'its filters and settings, then use them on any other picture.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: inkSoft, height: 1.4),
                      ),
                    ),
                  )
                : GridView.builder(
                    padding: const EdgeInsets.all(12),
                    gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                        maxCrossAxisExtent: 240, mainAxisExtent: 280, crossAxisSpacing: 10, mainAxisSpacing: 10),
                    itemCount: session.recipes.length,
                    itemBuilder: (context, i) {
                      final r = session.recipes[i];
                      return Card(
                        key: ObjectKey(r),
                        margin: EdgeInsets.zero,
                        color: raised,
                        clipBehavior: Clip.antiAlias,
                        child: InkWell(
                          onTap: () => Navigator.pop(context, ('use', r)),
                          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                            Expanded(
                              child: GenomeImage(
                                  renderer: session.renderer, genome: r.genome, base: session.thumb, queued: true),
                            ),
                            Padding(
                              padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
                              child: Text(r.name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(fontWeight: FontWeight.w600)),
                            ),
                            Row(children: [
                              TextButton(
                                  onPressed: () => Navigator.pop(context, ('use', r)), child: const Text('Use')),
                              TextButton(
                                  onPressed: () => Navigator.pop(context, ('breed', r)), child: const Text('Breed')),
                              const Spacer(),
                              IconButton(
                                  onPressed: () => _delete(context, r),
                                  icon: const Icon(Icons.delete_outline, size: 20),
                                  tooltip: 'Delete recipe'),
                            ]),
                          ]),
                        ),
                      );
                    },
                  ),
          ),
        ),
      );
}
