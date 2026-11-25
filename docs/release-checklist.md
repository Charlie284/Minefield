# Release readiness checklist

Pre-release audit and verification for publishing Minefield as a public repo.
All work is local on branch `minefield-improve` (T3 worktree). Nothing has
been pushed, published, or made public.

## Audit: secrets, personal data, licenses — clean

| Check | Scope | Result |
| --- | --- | --- |
| Secret/token patterns (API keys, private keys, passwords, bearer tokens, AWS/GitHub token shapes) | All source, scripts, plist, docs, `Package.swift` | No matches |
| Personal data (emails, home paths, real names beyond the git author) | Same scope | Only `com.charlieharper.Minefield` bundle id and the author's git identity — both fine to publish |
| Full git history | Every reachable object across all commits (`a853769` initial app, `895d771` README/docs) | No secrets ever committed; no suspicious commits |
| Third-party licenses & attribution | Dependencies, bundled assets, fonts, icons | None: zero dependencies, no bundled resources; only SF Symbols system icons |
| `.gitignore` | `dist/`, `.build/` | Build outputs not committed |

**No `LICENSE` file exists.** Single-author repo (Charlie Harper), so
ownership is clear and any license can be added — see options below.

## Verification evidence

| Proof | Command / method | Result |
| --- | --- | --- |
| Engine tests | `swift test` | 7/7 pass (Swift 6.4, arm64) |
| Package build | `swift build -c release` | Clean, zero warnings |
| .app packaging | `./scripts/build-app.sh` | `dist/Minefield.app` assembled; `codesign -dv` confirms ad-hoc signature |
| Launch + render | Opened `dist/Minefield.app`, window verified on screen | Renders; see `docs/screenshots/` |
| Keyboard play | Arrow keys / Space / `F` / `⌘N` / `⌘1–3` driven through Accessibility API | All work; board accepts focus without a click |
| VoiceOver path | Per-cell `NSAccessibilityElement`s inspected and pressed via AX API (`AXPress`, "Toggle flag" rotor action) | Cells expose role/label/enabled; press reveals, custom action flags |
| End states | Loss triggered end-to-end: all mines revealed, exploded tile highlighted, "Mine triggered" status, burst face | Verified visually |

## Remaining steps before publishing

- [ ] Choose a license and add `LICENSE` (see below), update README License section.
- [ ] Decide on commit authorship shown publicly: current author identity is the
      GitHub `noreply` address — fine as-is, or set a preferred one.
- [x] Rename the branch off the `t3/`/`eko/` worktree convention — done,
      branch is now `minefield-improve`.
- [ ] Distribution decision: ad-hoc signature is fine for source+README builds,
      but a downloadable `.app` for others needs an Apple Developer ID cert +
      notarization (`codesign --sign "Developer ID Application"` +
      `xcrun notarytool`). Alternatively document "build from source" only.
- [ ] Flip repo visibility on GitHub (or push to a public remote).
- [ ] Optional: tag `v1.0` after LICENSE lands.

## License options (no LICENSE file yet)

Ownership is unambiguous — sole author, no third-party code or assets — so any
of these can be adopted cleanly:

| License | One-line take |
| --- | --- |
| **MIT** (recommended) | The natural default for a small personal project: maximal reuse, zero friction, standard for macOS sample apps. |
| **Apache-2.0** | MIT plus an explicit patent grant; slightly heavier, worth it only if patent concerns are real. |
| **BSD-3-Clause** | MIT plus a non-endorsement clause; nearly equivalent in practice. |
| **GPLv3** | Keeps derivatives open-source; unusual for a small game and deters reuse. |
| **CC0 / Unlicense** | Public-domain-equivalent; fine but MIT communicates intent more conventionally. |
| *(none)* | All rights reserved — GitHub ToS still allows forking/viewing, but nobody may legally reuse the code. |

Recommendation: MIT. Add `LICENSE` with the standard text, copyright
"Charlie Harper" + year, and update the README License section.

## Screenshots

In `docs/screenshots/` — captured from the current build on this machine:

- `minefield-playing.png` — Beginner board mid-game, toolbar + status footer
- `minefield-expert.png` — Expert board filling the window
- `minefield-gameover.png` — Loss state: all mines revealed, burst face
