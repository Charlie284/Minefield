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

  @Test("Chording with the right count but a wrong flag hits a mine")
  func chordWithWrongFlagLoses() {
    let mine = Coordinate(column: 0, row: 0)
    let center = Coordinate(column: 1, row: 1)
    let wrongFlag = Coordinate(column: 2, row: 2)
    var board = GameBoard(width: 3, height: 3, mineLocations: [mine])

    board.reveal(at: center)
    board.toggleFlag(at: wrongFlag)
    board.reveal(at: center)

    #expect(board.phase == .lost(exploded: mine))
    #expect(board[mine].isRevealed)
    #expect(!board[wrongFlag].isRevealed)
  }

  @Test("Chording does nothing when adjacent flags do not match", arguments: [0, 2])
  func chordWithMismatchedFlagCount(flagCount: Int) {
    let mine = Coordinate(column: 0, row: 0)
    let center = Coordinate(column: 1, row: 1)
    let extraFlag = Coordinate(column: 2, row: 2)
    var board = GameBoard(width: 3, height: 3, mineLocations: [mine])

    board.reveal(at: center)
    for flag in [mine, extraFlag].prefix(flagCount) {
      board.toggleFlag(at: flag)
    }
    let cellsBeforeChord = board.cells

    board.reveal(at: center)

    #expect(board.phase == .playing)
    #expect(board.cells == cellsBeforeChord)
  }

  @Test("A dense board protects just the first tile when necessary")
  func denseBoardFirstReveal() {
    let first = Coordinate(column: 1, row: 0)
    var board = GameBoard(width: 2, height: 2, mineCount: 3)

    board.reveal(at: first)

    #expect(!board[first].isMine)
    #expect(board[first].isRevealed)
    #expect(board.neighbors(of: first).allSatisfy { board[$0].isMine })
    #expect(board.phase == .won)
  }

  @Test("Reveal and flag inputs are ignored after the game ends", arguments: [false, true])
  func finishedBoardIgnoresInput(win: Bool) {
    let mine = Coordinate(column: 0, row: 0)
    let safeTiles = [
      Coordinate(column: 1, row: 0),
      Coordinate(column: 0, row: 1),
      Coordinate(column: 1, row: 1),
    ]
    var board = GameBoard(width: 2, height: 2, mineLocations: [mine])

    for tile in win ? safeTiles : [mine] {
      board.reveal(at: tile)
    }
    let finishedPhase: GamePhase = win ? .won : .lost(exploded: mine)
    let finishedCells = board.cells
    #expect(board.phase == finishedPhase)

    for tile in safeTiles + [mine] {
      board.reveal(at: tile)
      board.toggleFlag(at: tile)
    }

    #expect(board.phase == finishedPhase)
    #expect(board.cells == finishedCells)
  }
}
