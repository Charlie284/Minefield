import Foundation

public struct Coordinate: Hashable, Sendable {
  public let column: Int
  public let row: Int

  public init(column: Int, row: Int) {
    self.column = column
    self.row = row
  }
}

public struct Cell: Equatable, Sendable {
  public internal(set) var isMine = false
  public internal(set) var isRevealed = false
  public internal(set) var isFlagged = false
  public internal(set) var adjacentMineCount = 0

  public init() {}
}

public enum GamePhase: Equatable, Sendable {
  case ready
  case playing
  case won
  case lost(exploded: Coordinate)
}

public struct GameBoard: Sendable {
  public let width: Int
  public let height: Int
  public let mineCount: Int
  public private(set) var cells: [Cell]
  public private(set) var phase: GamePhase = .ready

  public init(width: Int, height: Int, mineCount: Int) {
    precondition(width > 0 && height > 0)
    precondition(mineCount > 0 && mineCount < width * height)
    self.width = width
    self.height = height
    self.mineCount = mineCount
    self.cells = Array(repeating: Cell(), count: width * height)
  }

  public init(difficulty: Difficulty) {
    self.init(
      width: difficulty.width,
      height: difficulty.height,
      mineCount: difficulty.mineCount
    )
  }

  init(width: Int, height: Int, mineLocations: Set<Coordinate>) {
    precondition(!mineLocations.isEmpty && mineLocations.count < width * height)
    precondition(
      mineLocations.allSatisfy {
        $0.column >= 0 && $0.column < width && $0.row >= 0 && $0.row < height
      })
    self.width = width
    self.height = height
    self.mineCount = mineLocations.count
    self.cells = Array(repeating: Cell(), count: width * height)
    self.phase = .playing

    for mine in mineLocations {
      cells[mine.row * width + mine.column].isMine = true
    }
    for row in 0..<height {
      for column in 0..<width {
        let coordinate = Coordinate(column: column, row: row)
        let target = row * width + column
        guard !cells[target].isMine else { continue }
        cells[target].adjacentMineCount = neighbors(of: coordinate).reduce(into: 0) {
          count, neighbor in
          if cells[neighbor.row * width + neighbor.column].isMine {
            count += 1
          }
        }
      }
    }
  }

  public var flagCount: Int {
    cells.lazy.filter(\.isFlagged).count
  }

  public var remainingMineCount: Int {
    max(0, mineCount - flagCount)
  }

  public subscript(_ coordinate: Coordinate) -> Cell {
    cells[index(for: coordinate)]
  }

  public func contains(_ coordinate: Coordinate) -> Bool {
    coordinate.column >= 0 && coordinate.column < width
      && coordinate.row >= 0 && coordinate.row < height
  }

  public func neighbors(of coordinate: Coordinate) -> [Coordinate] {
    (-1...1).flatMap { rowOffset in
      (-1...1).compactMap { columnOffset in
        guard rowOffset != 0 || columnOffset != 0 else { return nil }
        let neighbor = Coordinate(
          column: coordinate.column + columnOffset,
          row: coordinate.row + rowOffset
        )
        return contains(neighbor) ? neighbor : nil
      }
    }
  }

  public mutating func toggleFlag(at coordinate: Coordinate) {
    guard contains(coordinate), !isFinished else { return }
    let target = index(for: coordinate)
    guard !cells[target].isRevealed else { return }
    cells[target].isFlagged.toggle()
  }

  public mutating func reveal(at coordinate: Coordinate) {
    guard contains(coordinate), !isFinished else { return }

    let target = index(for: coordinate)
    guard !cells[target].isFlagged else { return }

    if phase == .ready {
      placeMines(avoiding: coordinate)
      phase = .playing
    }

    if cells[target].isRevealed {
      chord(at: coordinate)
    } else {
      revealUnflaggedCell(at: coordinate)
    }

    updateWinState()
  }

  public var isFinished: Bool {
    switch phase {
    case .won, .lost: true
    case .ready, .playing: false
    }
  }

  private mutating func placeMines(avoiding firstReveal: Coordinate) {
    let generousSafeArea = Set(neighbors(of: firstReveal) + [firstReveal])
    let safeArea =
      width * height - generousSafeArea.count >= mineCount
      ? generousSafeArea
      : [firstReveal]

    var candidates = cells.indices.filter { index in
      !safeArea.contains(coordinate(for: index))
    }
    candidates.shuffle()

    for mineIndex in candidates.prefix(mineCount) {
      cells[mineIndex].isMine = true
    }

    for index in cells.indices where !cells[index].isMine {
      let coordinate = coordinate(for: index)
      var adjacentMines = 0
      for neighbor in neighbors(of: coordinate) {
        if cells[self.index(for: neighbor)].isMine {
          adjacentMines += 1
        }
      }
      cells[index].adjacentMineCount = adjacentMines
    }
  }

  private mutating func chord(at coordinate: Coordinate) {
    let target = cells[index(for: coordinate)]
    guard target.adjacentMineCount > 0 else { return }

    let adjacent = neighbors(of: coordinate)
    var adjacentFlags = 0
    for neighbor in adjacent where cells[index(for: neighbor)].isFlagged {
      adjacentFlags += 1
    }
    guard adjacentFlags == target.adjacentMineCount else { return }

    for neighbor in adjacent where !cells[index(for: neighbor)].isFlagged {
      revealUnflaggedCell(at: neighbor)
      if isFinished { return }
    }
  }

  private mutating func revealUnflaggedCell(at coordinate: Coordinate) {
    let target = index(for: coordinate)
    guard !cells[target].isRevealed, !cells[target].isFlagged else { return }

    if cells[target].isMine {
      cells[target].isRevealed = true
      revealAllMines()
      phase = .lost(exploded: coordinate)
      return
    }

    var queue = [coordinate]
    var visited: Set<Coordinate> = []

    while let current = queue.popLast() {
      guard visited.insert(current).inserted else { continue }
      let currentIndex = index(for: current)
      guard !cells[currentIndex].isFlagged, !cells[currentIndex].isMine else { continue }

      cells[currentIndex].isRevealed = true
      if cells[currentIndex].adjacentMineCount == 0 {
        queue.append(contentsOf: neighbors(of: current))
      }
    }
  }

  private mutating func revealAllMines() {
    for index in cells.indices where cells[index].isMine {
      cells[index].isRevealed = true
    }
  }

  private mutating func updateWinState() {
    guard !isFinished else { return }
    let hiddenSafeCellExists = cells.contains { !$0.isMine && !$0.isRevealed }
    guard !hiddenSafeCellExists else { return }

    for index in cells.indices where cells[index].isMine {
      cells[index].isFlagged = true
    }
    phase = .won
  }

  private func index(for coordinate: Coordinate) -> Int {
    coordinate.row * width + coordinate.column
  }

  private func coordinate(for index: Int) -> Coordinate {
    Coordinate(column: index % width, row: index / width)
  }
}
