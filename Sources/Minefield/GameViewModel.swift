import Combine
import Foundation
import MinefieldCore

@MainActor
final class GameViewModel: ObservableObject {
  private static let difficultyKey = "lastDifficulty"

  @Published private(set) var board: GameBoard
  @Published private(set) var difficulty: Difficulty
  @Published private(set) var elapsedSeconds = 0

  private let defaults: UserDefaults
  private var startedAt: Date?

  init(defaults: UserDefaults = .standard) {
    self.defaults = defaults
    let difficulty = defaults.string(forKey: Self.difficultyKey)
      .flatMap(Difficulty.init(rawValue:)) ?? .beginner
    self.difficulty = difficulty
    self.board = GameBoard(difficulty: difficulty)
  }

  var statusTitle: String {
    switch board.phase {
    case .ready: "Ready when you are"
    case .playing: "Clear the field"
    case .won: "Field cleared"
    case .lost: "Mine triggered"
    }
  }

  var statusDetail: String {
    switch board.phase {
    case .ready: "Your first move is always safe"
    case .playing: "Use the numbers to find every mine"
    case .won: "No guesses left behind"
    case .lost: "That one was armed"
    }
  }

  var faceSymbol: String {
    switch board.phase {
    case .ready: "sparkles"
    case .playing: "face.smiling"
    case .won: "trophy.fill"
    case .lost: "burst.fill"
    }
  }

  func newGame(difficulty: Difficulty? = nil) {
    if let difficulty {
      self.difficulty = difficulty
      defaults.set(difficulty.rawValue, forKey: Self.difficultyKey)
    }
    board = GameBoard(difficulty: self.difficulty)
    startedAt = nil
    elapsedSeconds = 0
  }

  func reveal(_ coordinate: Coordinate) {
    let wasReady = board.phase == .ready
    board.reveal(at: coordinate)

    if wasReady && board.phase != .ready {
      startedAt = Date()
    }
    stopClockIfNeeded()
  }

  func toggleFlag(_ coordinate: Coordinate) {
    board.toggleFlag(at: coordinate)
  }

  func tick(at date: Date = Date()) {
    guard let startedAt, !board.isFinished else { return }
    elapsedSeconds = min(999, max(0, Int(date.timeIntervalSince(startedAt))))
  }

  private func stopClockIfNeeded() {
    guard board.isFinished, let startedAt else { return }
    elapsedSeconds = min(999, max(0, Int(Date().timeIntervalSince(startedAt))))
    self.startedAt = nil
  }
}
