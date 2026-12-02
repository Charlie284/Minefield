import AppKit
import MinefieldCore
import Testing

@testable import Minefield

@MainActor
@Test("Accessibility frames follow flipped board rows and window movement")
func accessibilityFramesFollowTiles() throws {
  _ = NSApplication.shared
  let window = NSWindow(
    contentRect: NSRect(x: 100, y: 100, width: 270, height: 270),
    styleMask: [.borderless], backing: .buffered, defer: false
  )
  let board = MineBoardView(frame: NSRect(x: 0, y: 0, width: 270, height: 270))
  window.contentView = board
  let cells = try #require(board.accessibilityChildren() as? [NSAccessibilityElement])
  let boardFrame = window.convertToScreen(board.convert(board.bounds, to: nil))
  let first = cells[0].accessibilityFrame()
  let last = cells[80].accessibilityFrame()

  #expect(first.minX == boardFrame.minX + 1.5)
  #expect(first.maxY == boardFrame.maxY - 1.5)
  #expect(last.maxX == boardFrame.maxX - 1.5)
  #expect(last.minY == boardFrame.minY + 1.5)

  window.setFrameOrigin(NSPoint(x: 120, y: 140))
  #expect(cells[0].accessibilityFrame() == first.offsetBy(dx: 20, dy: 40))

  board.board = GameBoard(difficulty: .expert)
  #expect(cells[0].accessibilityFrame().isEmpty)
}
