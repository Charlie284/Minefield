# Architecture

Minefield separates the game engine from the app shell: `MinefieldCore` is a
dependency-free Swift library, and `Minefield` is a SwiftUI/AppKit executable
that renders and drives it.

## Modules

### MinefieldCore (`Sources/MinefieldCore`)

A pure value-type engine. There is no framework code, no I/O, and no time —
everything is derived from board state.

- **`Cell`** — one grid tile: `isMine`, `isRevealed`, `isFlagged`,
  `adjacentMineCount`. Cells are mutated only through `GameBoard` mutating
  methods.
- **`Coordinate`** — `(column, row)` position. The board stores cells in one
  flat array, indexed `row * width + column`.
- **`GamePhase`** — `.ready` (no mines placed yet), `.playing`,
  `.won`, `.lost(exploded:)`. `isFinished` covers `.won` and `.lost`.
- **`GameBoard`** — the board and its rules. Public mutating API:
  - `reveal(at:)`: on the first call it places mines (first-clear
    protection), then reveals the tile, or *chords* if the tile is already
    revealed. Afterwards it checks the win condition.
  - `toggleFlag(at:)`: flips the flag on an unrevealed tile.
- **`Difficulty`** — the three board presets (9×9/10, 16×16/40, 30×16/99).

### Minefield app (`Sources/Minefield`)

- **`MinefieldApp`** (`@main`) — owns the single `GameViewModel` as a
  `@StateObject`, configures the single game window, and installs menu commands
  (`⌘N` new game, `⌘1/2/3` difficulty).
- **`GameViewModel`** (`@MainActor ObservableObject`) — wraps a `GameBoard`,
  exposes `board`, `difficulty`, `elapsedSeconds`, and status text/symbols per
  phase. Starts the clock on the first reveal and freezes it when the board
  finishes. Only the last difficulty is stored in `UserDefaults`; a relaunch
  begins with a fresh board.
- **`ContentView`** — the SwiftUI layout and the 0.5 s `Timer` publisher that
  drives `tick(at:)`. Difficulty picker, mine/time counters, and the new-game
  face button live in the `.toolbar`; a status footer carries hints.
- **`BoardCanvas`** — an `NSViewRepresentable` wrapping `MineBoardView`, a
  custom `NSView` that draws every cell with `draw(_:)` and translates mouse
  and key events into `onReveal`/`onFlag` callbacks. It also exposes one
  `NSAccessibilityElement` per cell so VoiceOver can reveal and flag tiles.

## Data flow

```
input (mouse/key in MineBoardView, menus in MinefieldApp)
        │  onReveal / onFlag / newGame / difficulty
        ▼
GameViewModel  ── mutates ──▶  GameBoard (value type)
        │                          │ phase, cells
        │  @Published board        ▼
        └────────────◀── SwiftUI re-render (ContentView → BoardCanvas.updateNSView)
```

The board is a struct, so there is exactly one source of truth: each mutation
produces a new published value and SwiftUI/AppKit re-render from it. The view
never edits cells directly.

## First-clear protection

Mines do not exist while `phase == .ready`. The first `reveal(at:)` calls
`placeMines(avoiding:)`, which excludes the clicked tile — and, when the board
is large enough, its eight neighbors — from the mine candidate set, shuffles
the rest, and places `mineCount` mines. Only then are `adjacentMineCount`
values computed and the reveal proceeds. On boards too small to guarantee the
full 3×3 safe area, only the clicked tile is guaranteed safe.

## Reveal, flood fill, and chording

`reveal(at:)` has three paths:

1. **Unrevealed, unflagged tile** → `revealUnflaggedCell`. A mine loses the
   game and reveals all mines. Otherwise a breadth-first queue reveals the
   tile and, while it encounters tiles with `adjacentMineCount == 0`, expands
   to their neighbors (classic flood fill). Flagged cells and mines are never
   queued.
2. **Already revealed tile** → `chord`. If the tile's adjacent flag count
   exactly equals its `adjacentMineCount`, every unflagged neighbor is
   revealed through the same path as above; otherwise nothing happens.
3. **Flagged tile** → ignored.

After any reveal, `updateWinState` wins the game when no unrevealed safe cell
remains, auto-flagging all mines.

## Input handling

`MineBoardView` is a flipped (`isFlipped`), first-responder `NSView` with an
`NSTrackingArea` for hover. Left-click reveals, right-click flags, and arrow
keys move a keyboard selection cursor that Space/Return reveal and `F` flags.
The view scrolls the selected tile into view and clamps the selection when the
board dimensions change.
The view takes keyboard focus when it enters a window, so the board is
playable without clicking first.

For accessibility the view is a group element ("9 columns by 9 rows") whose
children are one `CellAccessibilityElement` per tile. Changing the board
dimensions invalidates the previous elements, including any retained by an
accessibility client. Each cell reports a role of button and a label like
"Row 3, column 5, 2 adjacent mines"; `accessibilityPerformPress` reveals and
a custom "Toggle flag" action flags. AX attribute requests are nonisolated
on a `@MainActor` view, so callbacks that touch view state run inside
`MainActor.assumeIsolated` (AppKit always serves them on the main thread).

## Timing

The engine knows nothing about time. `ContentView` publishes a 0.5 s timer
into `GameViewModel.tick(at:)`, which computes elapsed seconds from the
`startedAt` recorded on the first reveal, stops when the board is finished,
and clamps the display to 0–999.

## Build and packaging

`Package.swift` produces an executable (`Minefield`), a reusable library
(`MinefieldCore`), and a test target. `scripts/build-app.sh` runs a release
build with the standard SwiftPM settings, assembles `dist/Minefield.app` with
the binary, metadata, and icon, ad-hoc code-signs it
(`codesign --sign -`), and verifies the signature. The bundle runs locally but
is not notarized.
