# Minefield

A native macOS take on classic Minesweeper, built with SwiftUI and AppKit. The first clear always protects the selected tile and its neighbors, so every board starts from information rather than luck.

## Play

- Click a tile to clear it.
- Right-click a tile to place or remove a flag.
- Click a revealed number to clear its neighbors once the matching flags are placed.
- Use the arrow keys to select tiles, Space or Return to clear, and F to flag.
- Press Command-N for a fresh board. Command-1, Command-2, and Command-3 select the three difficulty levels.

## Run locally

Requires macOS 14 or later and Xcode.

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
