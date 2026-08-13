import Combine
import MinefieldCore
import SwiftUI

struct ContentView: View {
  @EnvironmentObject private var game: GameViewModel
  private let ticker = Timer.publish(every: 0.5, on: .main, in: .common).autoconnect()

  private let tileSize: CGFloat = 30

  var body: some View {
    ZStack {
      VisualEffectBackground(material: .underWindowBackground)
        .ignoresSafeArea()

      VStack(spacing: 18) {
        titleBar
        controls
        board
        helpText
      }
      .padding(24)
    }
    .onReceive(ticker) { game.tick(at: $0) }
  }

  private var titleBar: some View {
    HStack(alignment: .center, spacing: 16) {
      ZStack {
        RoundedRectangle(cornerRadius: 11, style: .continuous)
          .fill(Color.accentColor.gradient)
        Image(systemName: "square.grid.3x3.fill")
          .font(.system(size: 19, weight: .semibold))
          .foregroundStyle(.white)
      }
      .frame(width: 42, height: 42)
      .shadow(color: Color.accentColor.opacity(0.24), radius: 10, y: 4)

      VStack(alignment: .leading, spacing: 2) {
        Text("MINEFIELD")
          .font(.system(size: 17, weight: .bold, design: .rounded))
          .tracking(2.2)
        Text(game.statusDetail)
          .font(.system(size: 12.5))
          .foregroundStyle(.secondary)
      }

      Spacer()

      Text(game.statusTitle)
        .font(.system(size: 13, weight: .semibold))
        .foregroundStyle(statusColor)
        .padding(.horizontal, 12)
        .padding(.vertical, 7)
        .background(statusColor.opacity(0.11), in: Capsule())
    }
  }

  private var controls: some View {
    HStack(spacing: 12) {
      MetricCard(
        title: "MINES",
        value: String(format: "%03d", game.board.remainingMineCount),
        systemImage: "flag.fill"
      )

      Spacer(minLength: 12)

      Button {
        game.newGame()
      } label: {
        Image(systemName: game.faceSymbol)
          .contentTransition(.symbolEffect(.replace))
          .font(.system(size: 21, weight: .semibold))
          .frame(width: 44, height: 44)
          .background(.quaternary, in: Circle())
          .overlay(Circle().strokeBorder(.primary.opacity(0.08)))
      }
      .buttonStyle(.plain)
      .help("Start a new game (⌘N)")

      Spacer(minLength: 12)

      MetricCard(
        title: "TIME",
        value: String(format: "%03d", game.elapsedSeconds),
        systemImage: "timer"
      )
    }
    .overlay(alignment: .center) {
      difficultyPicker
        .offset(y: 44)
    }
    .padding(.bottom, 28)
  }

  private var difficultyPicker: some View {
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
    .frame(width: 330)
  }

  private var board: some View {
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
      .padding(10)
    }
    .scrollIndicators(.hidden)
    .background(.black.opacity(0.12), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
    .overlay {
      RoundedRectangle(cornerRadius: 18, style: .continuous)
        .strokeBorder(.primary.opacity(0.08))
    }
    .shadow(color: .black.opacity(0.10), radius: 18, y: 8)
  }

  private var helpText: some View {
    HStack(spacing: 16) {
      Label("Clear", systemImage: "cursorarrow.click")
      Label("Flag", systemImage: "flag")
      Text("Right-click or F")
    }
    .font(.system(size: 11.5, weight: .medium))
    .foregroundStyle(.tertiary)
    .accessibilityElement(children: .combine)
    .accessibilityLabel(
      "Click to clear. Right-click or press F to flag. Use arrow keys to move between cells.")
  }

  private var statusColor: Color {
    switch game.board.phase {
    case .ready, .playing: .accentColor
    case .won: .green
    case .lost: .red
    }
  }
}

private struct MetricCard: View {
  let title: String
  let value: String
  let systemImage: String

  var body: some View {
    HStack(spacing: 10) {
      Image(systemName: systemImage)
        .font(.system(size: 13, weight: .semibold))
        .foregroundStyle(Color.accentColor)
        .frame(width: 28, height: 28)
        .background(Color.accentColor.opacity(0.10), in: RoundedRectangle(cornerRadius: 8))

      VStack(alignment: .leading, spacing: 0) {
        Text(title)
          .font(.system(size: 9, weight: .bold))
          .tracking(1.2)
          .foregroundStyle(.secondary)
        Text(value)
          .font(.system(size: 20, weight: .semibold, design: .monospaced))
          .contentTransition(.numericText())
      }
    }
    .frame(width: 112, alignment: .leading)
    .padding(.horizontal, 12)
    .padding(.vertical, 9)
    .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 13, style: .continuous))
    .overlay(RoundedRectangle(cornerRadius: 13).strokeBorder(.primary.opacity(0.07)))
  }
}

private struct VisualEffectBackground: NSViewRepresentable {
  let material: NSVisualEffectView.Material

  func makeNSView(context: Context) -> NSVisualEffectView {
    let view = NSVisualEffectView()
    view.material = material
    view.blendingMode = .behindWindow
    view.state = .active
    return view
  }

  func updateNSView(_ view: NSVisualEffectView, context: Context) {
    view.material = material
  }
}
