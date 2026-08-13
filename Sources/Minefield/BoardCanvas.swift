import AppKit
import MinefieldCore
import SwiftUI

struct BoardCanvas: NSViewRepresentable {
  let board: GameBoard
  let tileSize: CGFloat
  let onReveal: (Coordinate) -> Void
  let onFlag: (Coordinate) -> Void

  func makeNSView(context: Context) -> MineBoardView {
    let view = MineBoardView()
    view.board = board
    view.tileSize = tileSize
    view.onReveal = onReveal
    view.onFlag = onFlag
    return view
  }

  func updateNSView(_ view: MineBoardView, context: Context) {
    view.board = board
    view.tileSize = tileSize
    view.onReveal = onReveal
    view.onFlag = onFlag
    view.needsDisplay = true
  }
}

final class MineBoardView: NSView {
  var board = GameBoard(difficulty: .beginner)
  var tileSize: CGFloat = 30
  var onReveal: ((Coordinate) -> Void)?
  var onFlag: ((Coordinate) -> Void)?

  private var hoveredCell: Coordinate?
  private var selectedCell = Coordinate(column: 0, row: 0)
  private var trackingAreaReference: NSTrackingArea?

  override var isFlipped: Bool { true }
  override var acceptsFirstResponder: Bool { true }
  override var focusRingType: NSFocusRingType {
    get { .none }
    set {}
  }

  override func updateTrackingAreas() {
    super.updateTrackingAreas()
    if let trackingAreaReference {
      removeTrackingArea(trackingAreaReference)
    }
    let area = NSTrackingArea(
      rect: bounds,
      options: [.activeInKeyWindow, .mouseMoved, .mouseEnteredAndExited],
      owner: self
    )
    addTrackingArea(area)
    trackingAreaReference = area
  }

  override func mouseMoved(with event: NSEvent) {
    updateHover(with: event)
  }

  override func mouseExited(with event: NSEvent) {
    hoveredCell = nil
    needsDisplay = true
  }

  override func mouseDown(with event: NSEvent) {
    guard let coordinate = coordinate(at: convert(event.locationInWindow, from: nil)) else {
      return
    }
    window?.makeFirstResponder(self)
    selectedCell = coordinate
    onReveal?(coordinate)
    needsDisplay = true
  }

  override func rightMouseDown(with event: NSEvent) {
    guard let coordinate = coordinate(at: convert(event.locationInWindow, from: nil)) else {
      return
    }
    window?.makeFirstResponder(self)
    selectedCell = coordinate
    onFlag?(coordinate)
    needsDisplay = true
  }

  override func keyDown(with event: NSEvent) {
    switch event.keyCode {
    case 123: moveSelection(column: -1, row: 0)
    case 124: moveSelection(column: 1, row: 0)
    case 125: moveSelection(column: 0, row: 1)
    case 126: moveSelection(column: 0, row: -1)
    case 36, 49: onReveal?(selectedCell)
    default:
      if event.charactersIgnoringModifiers?.lowercased() == "f" {
        onFlag?(selectedCell)
      } else {
        super.keyDown(with: event)
      }
    }
    needsDisplay = true
  }

  override func draw(_ dirtyRect: NSRect) {
    super.draw(dirtyRect)
    NSColor.clear.setFill()
    dirtyRect.fill()

    for row in 0..<board.height {
      for column in 0..<board.width {
        let coordinate = Coordinate(column: column, row: row)
        drawCell(board[coordinate], at: coordinate)
      }
    }
  }

  override func accessibilityRole() -> NSAccessibility.Role? {
    .group
  }

  override func accessibilityLabel() -> String? {
    "Minefield board, \(board.width) columns by \(board.height) rows"
  }

  private func updateHover(with event: NSEvent) {
    let next = coordinate(at: convert(event.locationInWindow, from: nil))
    guard next != hoveredCell else { return }
    hoveredCell = next
    needsDisplay = true
  }

  private func moveSelection(column: Int, row: Int) {
    selectedCell = Coordinate(
      column: min(board.width - 1, max(0, selectedCell.column + column)),
      row: min(board.height - 1, max(0, selectedCell.row + row))
    )
  }

  private func coordinate(at point: NSPoint) -> Coordinate? {
    let coordinate = Coordinate(
      column: Int(point.x / tileSize),
      row: Int(point.y / tileSize)
    )
    return board.contains(coordinate) ? coordinate : nil
  }

  private func cellRect(at coordinate: Coordinate) -> NSRect {
    NSRect(
      x: CGFloat(coordinate.column) * tileSize + 1,
      y: CGFloat(coordinate.row) * tileSize + 1,
      width: tileSize - 2,
      height: tileSize - 2
    )
  }

  private func drawCell(_ cell: Cell, at coordinate: Coordinate) {
    let rect = cellRect(at: coordinate)
    let path = NSBezierPath(roundedRect: rect, xRadius: 6, yRadius: 6)

    if cell.isRevealed {
      revealedColor.setFill()
      path.fill()
      revealedBorderColor.setStroke()
      path.lineWidth = 0.7
      path.stroke()
    } else {
      let top = coordinate == hoveredCell ? hiddenHoverTopColor : hiddenTopColor
      let bottom = coordinate == hoveredCell ? hiddenHoverBottomColor : hiddenBottomColor
      NSGradient(starting: top, ending: bottom)?.draw(in: path, angle: -90)
      hiddenBorderColor.setStroke()
      path.lineWidth = 0.8
      path.stroke()
    }

    if cell.isFlagged && !cell.isRevealed {
      drawFlag(in: rect)
    } else if cell.isRevealed && cell.isMine {
      drawMine(in: rect, exploded: isExploded(coordinate))
    } else if cell.isRevealed && cell.adjacentMineCount > 0 {
      drawNumber(cell.adjacentMineCount, in: rect)
    }

    if window?.firstResponder === self && coordinate == selectedCell {
      let focus = NSBezierPath(roundedRect: rect.insetBy(dx: 2, dy: 2), xRadius: 4, yRadius: 4)
      NSColor.controlAccentColor.withAlphaComponent(0.9).setStroke()
      focus.lineWidth = 2
      focus.stroke()
    }
  }

  private func drawNumber(_ number: Int, in rect: NSRect) {
    let text = String(number) as NSString
    let font = NSFont.monospacedSystemFont(ofSize: 15, weight: .bold)
    let attributes: [NSAttributedString.Key: Any] = [
      .font: font,
      .foregroundColor: numberColor(number),
      .paragraphStyle: centeredParagraphStyle,
    ]
    let textHeight = font.ascender - font.descender
    let textRect = NSRect(
      x: rect.minX,
      y: rect.midY - textHeight / 2 - 1,
      width: rect.width,
      height: textHeight + 2
    )
    text.draw(in: textRect, withAttributes: attributes)
  }

  private func drawFlag(in rect: NSRect) {
    let pole = NSBezierPath()
    pole.move(to: NSPoint(x: rect.midX - 2, y: rect.minY + 8))
    pole.line(to: NSPoint(x: rect.midX - 2, y: rect.maxY - 7))
    pole.lineWidth = 2
    flagPoleColor.setStroke()
    pole.stroke()

    let base = NSBezierPath()
    base.move(to: NSPoint(x: rect.midX - 7, y: rect.maxY - 7))
    base.line(to: NSPoint(x: rect.midX + 5, y: rect.maxY - 7))
    base.lineWidth = 2
    flagPoleColor.setStroke()
    base.stroke()

    let flag = NSBezierPath()
    flag.move(to: NSPoint(x: rect.midX - 1, y: rect.minY + 7))
    flag.line(to: NSPoint(x: rect.midX + 8, y: rect.minY + 11))
    flag.line(to: NSPoint(x: rect.midX - 1, y: rect.minY + 15))
    flag.close()
    NSColor.systemRed.setFill()
    flag.fill()
  }

  private func drawMine(in rect: NSRect, exploded: Bool) {
    if exploded {
      let blast = NSBezierPath(ovalIn: rect.insetBy(dx: 3, dy: 3))
      NSColor.systemRed.withAlphaComponent(0.22).setFill()
      blast.fill()
    }

    let center = NSPoint(x: rect.midX, y: rect.midY)
    let rays = NSBezierPath()
    for angle in stride(from: 0.0, to: Double.pi * 2, by: Double.pi / 4) {
      rays.move(to: NSPoint(x: center.x + cos(angle) * 5, y: center.y + sin(angle) * 5))
      rays.line(to: NSPoint(x: center.x + cos(angle) * 9, y: center.y + sin(angle) * 9))
    }
    rays.lineWidth = 1.7
    mineColor.setStroke()
    rays.stroke()

    let body = NSBezierPath(
      ovalIn: NSRect(x: center.x - 5.5, y: center.y - 5.5, width: 11, height: 11))
    (exploded ? NSColor.systemRed : mineColor).setFill()
    body.fill()

    let shine = NSBezierPath(
      ovalIn: NSRect(x: center.x - 2.8, y: center.y - 3.2, width: 2.4, height: 2.4))
    NSColor.white.withAlphaComponent(0.75).setFill()
    shine.fill()
  }

  private func isExploded(_ coordinate: Coordinate) -> Bool {
    if case .lost(let exploded) = board.phase {
      return exploded == coordinate
    }
    return false
  }

  private var centeredParagraphStyle: NSParagraphStyle {
    let style = NSMutableParagraphStyle()
    style.alignment = .center
    return style
  }

  private func numberColor(_ number: Int) -> NSColor {
    switch number {
    case 1: .systemBlue
    case 2: .systemGreen
    case 3: .systemRed
    case 4: .systemIndigo
    case 5: .systemBrown
    case 6: .systemTeal
    case 7: textColor
    default: .systemGray
    }
  }

  private var isDark: Bool {
    effectiveAppearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua
  }

  private var hiddenTopColor: NSColor {
    isDark ? NSColor(white: 0.27, alpha: 1) : NSColor(white: 0.92, alpha: 1)
  }
  private var hiddenBottomColor: NSColor {
    isDark ? NSColor(white: 0.18, alpha: 1) : NSColor(white: 0.80, alpha: 1)
  }
  private var hiddenHoverTopColor: NSColor {
    NSColor.controlAccentColor.withAlphaComponent(isDark ? 0.65 : 0.42)
  }
  private var hiddenHoverBottomColor: NSColor {
    NSColor.controlAccentColor.withAlphaComponent(isDark ? 0.38 : 0.20)
  }
  private var hiddenBorderColor: NSColor {
    isDark ? NSColor.white.withAlphaComponent(0.09) : NSColor.black.withAlphaComponent(0.13)
  }
  private var revealedColor: NSColor {
    isDark ? NSColor(white: 0.11, alpha: 0.84) : NSColor(white: 0.95, alpha: 0.88)
  }
  private var revealedBorderColor: NSColor {
    isDark ? NSColor.white.withAlphaComponent(0.055) : NSColor.black.withAlphaComponent(0.07)
  }
  private var mineColor: NSColor {
    isDark ? NSColor(white: 0.88, alpha: 1) : NSColor(white: 0.20, alpha: 1)
  }
  private var flagPoleColor: NSColor {
    isDark ? NSColor(white: 0.88, alpha: 1) : NSColor(white: 0.28, alpha: 1)
  }
  private var textColor: NSColor { isDark ? .white : .black }
}
