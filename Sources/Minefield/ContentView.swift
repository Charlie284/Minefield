import Combine
import MinefieldCore
import SwiftUI

struct ContentView: View {
  @EnvironmentObject private var game: GameViewModel
  private let ticker = Timer.publish(every: 0.5, on: .main, in: .common).autoconnect()

  private let tileSize: CGFloat = 30

  var body: some View {
    VStack(spacing: 0) {
      board
        .padding(EdgeInsets(top: 16, leading: 20, bottom: 8, trailing: 20))
      footer
    }
    .frame(maxWidth: .infinity, maxHeight: .infinity)
    .background(Color(nsColor: .windowBackgroundColor))
    .toolbar {
      ToolbarItem(placement: .navigation) {
        Picker(
          "Difficulty",
          selection: Binding(
            get: { game.difficulty },
            set: { game.newGame(difficulty: $0) }
          )
        ) {
          ForEach(Difficulty.allCases) { difficulty in
            Text(difficulty.title).tag(difficulty)
          }
        }
        .labelsHidden()
        .pickerStyle(.segmented)
        .frame(width: 240)
      }
      ToolbarItem(placement: .primaryAction) {
        HStack(spacing: 16) {
          counter(
            title: "Mines",
            value: String(format: "%03d", game.board.remainingMineCount),
            systemImage: "flag.fill"
          )
          Button {
            game.newGame()
          } label: {
            Image(systemName: game.faceSymbol)
              .contentTransition(.symbolEffect(.replace))
              .font(.system(size: 15, weight: .semibold))
          }
          .buttonStyle(.bordered)
          .help("Start a new game (⌘N)")
          .accessibilityLabel("New game")
          .accessibilityValue(game.statusTitle)
          counter(
            title: "Time",
            value: String(format: "%03d", game.elapsedSeconds),
            systemImage: "timer"
          )
        }
      }
    }
    .onReceive(ticker) { game.tick(at: $0) }
  }

  private func counter(title: String, value: String, systemImage: String) -> some View {
    HStack(spacing: 6) {
      Image(systemName: systemImage)
        .foregroundStyle(.secondary)
      Text(value)
        .font(.body.monospacedDigit().weight(.semibold))
        .contentTransition(.numericText())
    }
    .accessibilityElement(children: .ignore)
    .accessibilityLabel(title)
    .accessibilityValue(value)
    .accessibilityAddTraits(.isStaticText)
  }

  private var board: some View {
    GeometryReader { proxy in
      ScrollView([.horizontal, .vertical]) {
        BoardCanvas(
          board: game.board,
          tileSize: tileSize,
          onReveal: game.reveal,
          onFlag: game.toggleFlag
        )
        .frame(
          width: CGFloat(game.board.width) * tileSize,
          height: CGFloat(game.board.height) * tileSize
        )
        .padding(12)
        .background(
          Color(nsColor: .controlBackgroundColor),
          in: RoundedRectangle(cornerRadius: 10, style: .continuous)
        )
        .overlay {
          RoundedRectangle(cornerRadius: 10, style: .continuous)
            .strokeBorder(.separator.opacity(0.6))
        }
        .frame(minWidth: proxy.size.width, minHeight: proxy.size.height)
      }
      .scrollIndicators(.hidden)
    }
  }

  private var footer: some View {
    VStack(spacing: 0) {
      Divider()
      HStack {
        Text(game.statusTitle)
          .font(.callout.weight(.medium))
          .foregroundStyle(statusColor)
        Text(game.statusDetail)
          .font(.callout)
          .foregroundStyle(.secondary)
        Spacer()
        Text("Click to clear · Right-click or F to flag · Arrows + Space")
          .font(.caption)
          .foregroundStyle(.tertiary)
      }
      .padding(.horizontal, 20)
      .padding(.vertical, 10)
      .accessibilityElement(children: .combine)
    }
  }

  private var statusColor: Color {
    switch game.board.phase {
    case .ready, .playing: .secondary
    case .won: .green
    case .lost: .red
    }
  }
}
