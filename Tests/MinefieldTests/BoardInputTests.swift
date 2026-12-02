import AppKit
import MinefieldCore
import Testing

@testable import Minefield

@MainActor
@Test("Refocusing a scrolled board by mouse keeps the clicked tile visible", arguments: [false, true])
func mouseClickKeepsTileVisible(rightClick: Bool) throws {
  _ = NSApplication.shared
  let frame = NSRect(x: 0, y: 0, width: 270, height: 270)
  let window = NSWindow(contentRect: frame, styleMask: [.borderless], backing: .buffered, defer: false)
  let scrollView = NSScrollView(frame: frame)
  let board = MineBoardView(frame: NSRect(x: 0, y: 0, width: 900, height: 480))
  board.board = GameBoard(difficulty: .expert)
  scrollView.documentView = board
  window.contentView = scrollView
  defer { scrollView.documentView = nil }

  try #require(window.makeFirstResponder(nil))
  try #require(window.firstResponder !== board)
  let clipView = scrollView.contentView
  clipView.scroll(to: NSPoint(x: 480, y: clipView.bounds.minY))
  scrollView.reflectScrolledClipView(clipView)

  let viewport = scrollView.documentVisibleRect
  let clicked = Coordinate(
    column: Int(viewport.midX / board.tileSize), row: Int(viewport.midY / board.tileSize)
  )
  let tile = board.cellRect(at: clicked)
  try #require(viewport.contains(tile))
  try #require(!viewport.intersects(board.cellRect(at: Coordinate(column: 0, row: 0))))

  var revealed: Coordinate?
  var flagged: Coordinate?
  board.onReveal = { revealed = $0 }
  board.onFlag = { flagged = $0 }
  let event = try #require(NSEvent.mouseEvent(
    with: rightClick ? .rightMouseDown : .leftMouseDown,
    location: board.convert(NSPoint(x: tile.midX, y: tile.midY), to: nil),
    modifierFlags: [],
    timestamp: 0,
    windowNumber: window.windowNumber,
    context: nil,
    eventNumber: 0,
    clickCount: 1,
    pressure: 1
  ))

  if rightClick {
    board.rightMouseDown(with: event)
  } else {
    // AppKit makes the clicked view first responder before sending a left mouse-down.
    try #require(window.makeFirstResponder(board))
    #expect(scrollView.documentVisibleRect == viewport)
    board.mouseDown(with: event)
  }

  #expect(window.firstResponder === board)
  #expect(revealed == (rightClick ? nil : clicked))
  #expect(flagged == (rightClick ? clicked : nil))
  #expect(scrollView.documentVisibleRect.contains(tile))
  #expect(scrollView.documentVisibleRect == viewport)
}
