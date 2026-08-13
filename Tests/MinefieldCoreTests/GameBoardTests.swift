import Testing

@testable import MinefieldCore

@Suite("Game board")
struct GameBoardTests {
  @Test("The first revealed cell and its neighbors are safe")
  func firstRevealIsSafe() {
    var board = GameBoard(difficulty: .expert)
    let first = Coordinate(column: 12, row: 8)

    board.reveal(at: first)

    #expect(!board[first].isMine)
    #expect(board[first].isRevealed)
    #expect(board.neighbors(of: first).allSatisfy { !board[$0].isMine })
    #expect(board.cells.filter(\.isMine).count == Difficulty.expert.mineCount)
  }

  @Test("Flagging blocks reveal until the flag is removed")
  func flagsBlockReveal() {
    var board = GameBoard(difficulty: .beginner)
    let target = Coordinate(column: 3, row: 3)

    board.toggleFlag(at: target)
    board.reveal(at: target)

    #expect(board[target].isFlagged)
    #expect(!board[target].isRevealed)
    #expect(board.phase == .ready)

    board.toggleFlag(at: target)
    board.reveal(at: target)
    #expect(board[target].isRevealed)
    #expect(board.phase == .playing || board.phase == .won)
  }

  @Test("Mine and flag counters stay consistent")
  func flagCounter() {
    var board = GameBoard(difficulty: .beginner)
    let first = Coordinate(column: 0, row: 0)
    let second = Coordinate(column: 1, row: 0)

    board.toggleFlag(at: first)
    board.toggleFlag(at: second)
    #expect(board.flagCount == 2)
    #expect(board.remainingMineCount == 8)

    board.toggleFlag(at: first)
    #expect(board.flagCount == 1)
    #expect(board.remainingMineCount == 9)
  }

  @Test("Neighbor coordinates are clipped at board edges")
  func clippedNeighbors() {
    let board = GameBoard(difficulty: .beginner)
    let corner = Coordinate(column: 0, row: 0)
    let center = Coordinate(column: 4, row: 4)

    #expect(board.neighbors(of: corner).count == 3)
    #expect(board.neighbors(of: center).count == 8)
  }

  @Test("Revealing a mine ends the game and exposes the minefield")
  func lossRevealsMines() {
    let mines = [
      Coordinate(column: 0, row: 0),
      Coordinate(column: 2, row: 2),
    ]
    var board = GameBoard(width: 3, height: 3, mineLocations: Set(mines))

    board.reveal(at: mines[0])

    #expect(board.phase == .lost(exploded: mines[0]))
    #expect(mines.allSatisfy { board[$0].isRevealed })
  }

  @Test("Empty regions cascade and finish a solved board")
  func cascadingRevealWins() {
    let mine = Coordinate(column: 2, row: 2)
    var board = GameBoard(width: 3, height: 3, mineLocations: [mine])

    board.reveal(at: Coordinate(column: 0, row: 0))

    #expect(board.phase == .won)
    #expect(!board.cells.contains { !$0.isMine && !$0.isRevealed })
    #expect(board[mine].isFlagged)
  }

  @Test("Chord clearing opens neighbors when flags match the number")
  func chordClearing() {
    let mine = Coordinate(column: 0, row: 0)
    let center = Coordinate(column: 1, row: 1)
    var board = GameBoard(width: 3, height: 3, mineLocations: [mine])

    board.reveal(at: center)
    board.toggleFlag(at: mine)
    board.reveal(at: center)

    #expect(board.phase == .won)
    #expect(!board.cells.contains { !$0.isMine && !$0.isRevealed })
  }
}
