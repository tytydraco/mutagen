# Mutagen

Make art by mutation. Open a picture, or start from nothing, and pick your
favourite from a grid of variations. Each pick becomes the parent of the next
batch. Or choose from the whole list of filters yourself, each previewed on your
picture, and tune every setting, blend mode and mask by hand.

One Flutter codebase for Android, iOS, macOS, Windows, Linux and the web.

    flutter pub get
    flutter run                 # a connected phone, or -d macos / windows / linux / chrome
    flutter test

| Where | What |
|---|---|
| `shaders/fx/` | One GPU shader per filter. Its header is the filter's name, category and settings. |
| `shaders/compose.frag` | Blend modes, opacity and masks |
| `lib/engine/` | Recipes ("genomes"), mutation, rendering. No interface code. |
| `lib/session.dart` | The open picture, its family tree, saved recipes |
| `lib/ui/` | Screens |

To add a filter, see [ADDING_FILTERS.md](ADDING_FILTERS.md).

On a computer: Space mutates, 1-9 pick a variation, Backspace goes back, E
tunes, F flattens the filters into the picture, C opens the canvas, T shows the family tree, O opens a picture, S saves. In the
carousel, the left and right arrows move and Enter uses the filter.

## The web version

Every push to `main` runs the tests, builds the web app and commits it to
`docs/`, which GitHub Pages serves. Don't edit `docs/` by hand. To set Pages up,
go to Settings > Pages and choose "Deploy from a branch", `main`, `/docs`.
