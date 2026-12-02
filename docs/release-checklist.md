# Release checklist

Minefield is MIT licensed and distributed as source. The build script produces
an ad-hoc signed app for local use, not a notarized download.

## macOS verification

Verified on arm64 with macOS 26.6.2 (25G83), Xcode 26.6 (17F113), and
Apple Swift 6.3.3 (swiftlang-6.3.3.1.3, clang-2100.1.1.101). The package
requires Swift 6 and targets macOS 14 or later; macOS 14 was not tested.

- [x] Run `swift build`, `swift test`, and `./scripts/build-app.sh` on macOS.
- [x] Run `codesign --verify --deep --strict dist/Minefield.app`, then
  `open dist/Minefield.app`. Check the app icon in Finder and the Dock and the
  name, version (1.0, build 1), and copyright (© 2026 Charlie Harper) in
  **Minefield → About Minefield**.
- [x] Start a new game with the toolbar and ⌘N. Confirm that changing
  difficulty from the toolbar and with ⌘1/2/3 uses the same game window.
  Quit and reopen to check that the last difficulty is restored on a fresh board.
- [x] Clear and flag tiles by mouse and keyboard, and chord by clicking a
  numbered tile with matching adjacent flags. Navigate past the visible
  edge of an Expert board with the arrow keys, then switch to Beginner and
  verify that the selected tile scrolls into view and clamps to the smaller board.
- [x] Check that VoiceOver can read, clear, and flag cells and that
  Accessibility Inspector highlights the matching tile. With an accessibility
  client, retain an Expert tile beyond the Beginner board bounds, switch to
  Beginner, then query and press the retained element without affecting the
  new board or crashing the app.
- [x] Play through a win and a loss. Check the flags or revealed mines, the
  status message, and that the timer stops in each case.
- [x] Capture screenshots from the tested bundle and refresh the images in
  [`docs/screenshots`](screenshots/).

Do not make the repository public until the release checks are complete.
