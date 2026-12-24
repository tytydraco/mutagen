# Mutagen

Make art by stacking filters. Open a picture, or start from an empty canvas,
and pick from the whole list of filters, each previewed on your picture. Set how
each one blends, how strong it is and where it shows.

A group holds filters and layers of its own, in a screen like the main one, and
changes nothing outside it. Groups can hold groups, and each can be flattened
by itself.

One Flutter codebase for Android, iOS, macOS, Windows, Linux and the web.

    flutter pub get
    flutter run                 # a connected phone, or -d macos / windows / linux / chrome
    flutter test

| Where | What |
|---|---|
| `shaders/fx/` | One GPU shader per filter. Its header is the filter's name, category and settings. |
| `shaders/compose.frag` | Blend modes, opacity and masks |
| `lib/engine/` | The filters on a picture (a "genome" of "genes"), and rendering. No interface code. |
| `lib/scope.dart` | The list being worked on: the whole picture's, or a group's |
| `lib/session.dart` | The open picture, its undo history, settings |
| `lib/ui/` | Screens |

To add a filter, see [ADDING_FILTERS.md](ADDING_FILTERS.md).

On a computer: Ctrl+Z undoes, Ctrl+Shift+Z redoes, Ctrl+O opens a picture and
Ctrl+S saves. In the carousel, the left and right arrows move and Enter adds the
filter, or uses the choice. On a Mac, use Cmd.

## The web version

Every push to `main` runs the tests, builds the web app and commits it to
`docs/`, which GitHub Pages serves. Don't edit `docs/` by hand. To set Pages up,
go to Settings > Pages and choose "Deploy from a branch", `main`, `/docs`.
