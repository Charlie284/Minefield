import MinefieldCore
import SwiftUI

@main
struct MinefieldApp: App {
  @StateObject private var game = GameViewModel()

  var body: some Scene {
    Window("Minefield", id: "game") {
      ContentView()
        .environmentObject(game)
        .frame(minWidth: 560, minHeight: 460)
    }
    .defaultSize(width: 700, height: 560)
    .windowResizability(.contentMinSize)
    .commands {
      CommandGroup(replacing: .newItem) {
        Button("New Game") {
          game.newGame()
        }
        .keyboardShortcut("n")
      }

      CommandMenu("Game") {
        ForEach(Difficulty.allCases) { difficulty in
          Button(difficulty.title) {
            game.newGame(difficulty: difficulty)
          }
          .keyboardShortcut(difficulty.shortcut, modifiers: [.command])
        }
      }
    }
  }
}

extension Difficulty {
  fileprivate var shortcut: KeyEquivalent {
    switch self {
    case .beginner: "1"
    case .intermediate: "2"
    case .expert: "3"
    }
  }
}
