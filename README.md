# Minefield

A native macOS take on classic Minesweeper, built with SwiftUI and AppKit. The first clear always protects the selected tile and its neighbors, so every board starts from information rather than luck.

![Minefield mid-game on the Beginner board](docs/screenshots/minefield-playing.png)

<details>
<summary>More screenshots</summary>

| Expert board | Game over |
| --- | --- |
| ![Expert board filling the window](docs/screenshots/minefield-expert.png) | ![All mines revealed after a loss](docs/screenshots/minefield-gameover.png) |

</details>

## Requirements

- macOS 14 (Sonoma) or later
- A Swift 6 toolchain (included with Xcode 16 and later)

See the [release checklist](docs/release-checklist.md) for the macOS and Xcode
versions verified for the packaged app.

## Run locally

```sh
swift run Minefield
```

Run the game-engine tests with:

```sh
swift test
```

Create an ad-hoc signed app bundle with:

```sh
./scripts/build-app.sh
open dist/Minefield.app
```

The output bundle is suitable for local use. It is not Developer ID signed or notarized for distribution.

To regenerate the bundled icon artwork, run `python3 scripts/generate-icon.py`
in an environment with Pillow installed. A normal app build uses the checked-in icon.

## How to play

The goal is to reveal every tile that is not a mine. Flag the tiles you believe are mines; the counter in the toolbar shows how many mines remain unflagged.

| Action | Mouse | Keyboard |
| --- | --- | --- |
| Clear a tile | Left-click | Arrow keys to select, then Space or Return |
| Place or remove a flag | Right-click | Arrow keys to select, then `F` |
| Chord (clear neighbors of a revealed number once the matching flags are placed) | Click the revealed number | Space or Return on it |
| New game | Face button in the toolbar | `⌘N` |
| Change difficulty | Segmented control in the toolbar | `⌘1` Beginner, `⌘2` Intermediate, `⌘3` Expert |

The game is also playable through VoiceOver: the board exposes one element per tile — navigate to a tile and press it to reveal, or use the "Toggle flag" rotor action.

Minefield remembers the last selected difficulty. Relaunching starts a fresh game at that difficulty.

### Difficulty levels

| Level | Board | Mines |
| --- | --- | --- |
| Beginner | 9 × 9 | 10 |
| Intermediate | 16 × 16 | 40 |
| Expert | 30 × 16 | 99 |

### Rules and behaviors

- **First-clear protection.** Mines are placed after your first clear, never on the selected tile. When there is room, all of its neighbors are kept safe too, so the first move reveals a useful opening.
- **Flood fill.** Clearing a tile with zero adjacent mines recursively clears its neighbors, opening empty regions in one move.
- **Chording.** Re-clearing a revealed number clears its unflagged neighbors when the number of adjacent flags exactly equals the number. A wrong flag turns a chord into a mine hit.
- **Win condition.** Every non-mine tile revealed. Remaining mines are flagged automatically and the timer stops at its final value (capped at 999 seconds).
- **Losing.** Revealing a mine reveals all mines and marks the exploded tile.

## Project layout

```
Package.swift              SwiftPM manifest (executable + library + tests)
Sources/
  MinefieldCore/           Pure game engine, no UI dependencies
    GameBoard.swift        Board state machine: cells, mines, reveal, chord, win/loss
    Difficulty.swift       Board presets (dimensions and mine counts)
  Minefield/               macOS app target
    MinefieldApp.swift     @main entry point, window setup, menu commands
    GameViewModel.swift    @MainActor ObservableObject: board + timer for SwiftUI
    ContentView.swift      Layout: toolbar, board, status footer
    BoardCanvas.swift      NSViewRepresentable grid renderer, input, accessibility
Tests/
  MinefieldCoreTests/      Engine tests (swift-testing)
Support/                   App bundle metadata and icon
docs/
  architecture.md          Module overview and data flow
  screenshots/             README screenshots
  release-checklist.md     Verification steps for a macOS release
scripts/
  build-app.sh             Release build + ad-hoc signed .app bundle in dist/
dist/                      Build output (gitignored)
```

`MinefieldCore` is a standalone library product. The app target depends on it, so the engine can be tested and reused without the UI. See [docs/architecture.md](docs/architecture.md) for how the pieces fit together.

## Development

The engine is a value-type state machine: `GameBoard` is a `struct` whose `reveal(at:)` and `toggleFlag(at:)` are the only mutating entry points, and `GameViewModel` republishes it for SwiftUI. Tests use the [`swift-testing`](https://developer.apple.com/xcode/swift-testing/) framework (`@Suite`/`@Test`/`#expect`) and run against `MinefieldCore` only — `swift test` needs no display or simulator.

## License

Minefield is available under the [MIT License](LICENSE).
