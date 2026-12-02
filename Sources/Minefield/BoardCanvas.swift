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
  var board = GameBoard(difficulty: .beginner) {
    didSet {
      if board.width != oldValue.width || board.height != oldValue.height {
        selectedCell = clampedSelection(column: selectedCell.column, row: selectedCell.row)
        hoveredCell = nil
        for element in cellElements {
          element.view = nil
          element.setAccessibilityEnabled(false)
        }
        cellElements.removeAll()
        DispatchQueue.main.async { [weak self] in
          guard let self, self.window?.firstResponder === self else { return }
          self.scrollSelectionIntoView()
        }
      }
      if board.phase != oldValue.phase || board.cells != oldValue.cells {
        NSAccessibility.post(element: self, notification: .layoutChanged)
      }
    }
  }
  var tileSize: CGFloat = 30
  var onReveal: ((Coordinate) -> Void)?
  var onFlag: ((Coordinate) -> Void)?

  private var hoveredCell: Coordinate?
  private var selectedCell = Coordinate(column: 0, row: 0)
  private var trackingAreaReference: NSTrackingArea?
  private var cellElements: [CellAccessibilityElement] = []

  override var isFlipped: Bool { true }
  override var acceptsFirstResponder: Bool { true }
  override var focusRingType: NSFocusRingType {
    get { .none }
    set {}
  }

  override func viewDidMoveToWindow() {
    super.viewDidMoveToWindow()
    if window != nil {
      DispatchQueue.main.async { [weak self] in
        guard let self, let window = self.window else { return }
        window.makeFirstResponder(self)
      }
    }
  }

  override func becomeFirstResponder() -> Bool {
    guard super.becomeFirstResponder() else { return false }
    if window?.currentEvent?.type == .keyDown {
      scrollSelectionIntoView()
    }
    needsDisplay = true
    return true
  }

  override func resignFirstResponder() -> Bool {
    guard super.resignFirstResponder() else { return false }
    needsDisplay = true
    return true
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
    selectedCell = coordinate
    window?.makeFirstResponder(self)
    onReveal?(coordinate)
    needsDisplay = true
  }

  override func rightMouseDown(with event: NSEvent) {
    guard let coordinate = coordinate(at: convert(event.locationInWindow, from: nil)) else {
      return
    }
    selectedCell = coordinate
    window?.makeFirstResponder(self)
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

  override func isAccessibilityElement() -> Bool {
    true
  }

  override func accessibilityRole() -> NSAccessibility.Role? {
    .group
  }

  override func accessibilityLabel() -> String? {
    "Minefield board, \(board.width) columns by \(board.height) rows"
  }

  override func accessibilityChildren() -> [Any]? {
    if cellElements.isEmpty {
      cellElements = (0..<board.height).flatMap { row in
        (0..<board.width).map { column in
          CellAccessibilityElement(
            coordinate: Coordinate(column: column, row: row),
            view: self
          )
        }
      }
    }
    return cellElements
  }

  fileprivate func cellAccessibilityLabel(at coordinate: Coordinate) -> String? {
    guard board.contains(coordinate) else { return nil }
    let position = "Row \(coordinate.row + 1), column \(coordinate.column + 1)"
    let cell = board[coordinate]
    let state: String
    if cell.isFlagged && !cell.isRevealed {
      state = "flagged"
    } else if cell.isRevealed {
      if cell.isMine {
        state = "mine"
      } else if cell.adjacentMineCount > 0 {
        state =
          cell.adjacentMineCount == 1
          ? "1 adjacent mine" : "\(cell.adjacentMineCount) adjacent mines"
      } else {
        state = "empty"
      }
    } else {
      state = "hidden"
    }
    return "\(position), \(state)"
  }

  private func updateHover(with event: NSEvent) {
    let next = coordinate(at: convert(event.locationInWindow, from: nil))
    guard next != hoveredCell else { return }
    hoveredCell = next
    needsDisplay = true
  }

  private func moveSelection(column: Int, row: Int) {
    selectedCell = clampedSelection(
      column: selectedCell.column + column, row: selectedCell.row + row
    )
    scrollSelectionIntoView()
  }

  private func clampedSelection(column: Int, row: Int) -> Coordinate {
    Coordinate(
      column: min(board.width - 1, max(0, column)),
      row: min(board.height - 1, max(0, row))
    )
  }

  private func scrollSelectionIntoView() {
    scrollToVisible(cellRect(at: selectedCell))
  }

  private func coordinate(at point: NSPoint) -> Coordinate? {
    let coordinate = Coordinate(
      column: Int(point.x / tileSize),
      row: Int(point.y / tileSize)
    )
    return board.contains(coordinate) ? coordinate : nil
  }

  func cellRect(at coordinate: Coordinate) -> NSRect {
    NSRect(
      x: CGFloat(coordinate.column) * tileSize + 1.5,
      y: CGFloat(coordinate.row) * tileSize + 1.5,
      width: tileSize - 3,
      height: tileSize - 3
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
      NSColor.keyboardFocusIndicatorColor.setStroke()
      focus.lineWidth = 2
      focus.stroke()
    }
  }

  private lazy var numberFont: NSFont = {
    let base = NSFont.systemFont(ofSize: 15, weight: .bold)
    return base.fontDescriptor.withDesign(.rounded)
      .flatMap { NSFont(descriptor: $0, size: 15) } ?? base
  }()

  private func drawNumber(_ number: Int, in rect: NSRect) {
    let text = String(number) as NSString
    let font = numberFont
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
    let configuration = NSImage.SymbolConfiguration(
      pointSize: rect.height * 0.62, weight: .semibold
    ).applying(.init(paletteColors: [.systemRed]))
    guard
      let image = NSImage(systemSymbolName: "flag.fill", accessibilityDescription: nil)?
        .withSymbolConfiguration(configuration)
    else { return }
    let size = image.size
    image.draw(
      in: NSRect(
        x: rect.midX - size.width / 2,
        y: rect.midY - size.height / 2,
        width: size.width,
        height: size.height
      )
    )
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
    isDark ? NSColor(white: 0.30, alpha: 1) : NSColor(white: 0.97, alpha: 1)
  }
  private var hiddenBottomColor: NSColor {
    isDark ? NSColor(white: 0.21, alpha: 1) : NSColor(white: 0.85, alpha: 1)
  }
  private var hiddenHoverTopColor: NSColor {
    isDark ? NSColor(white: 0.37, alpha: 1) : NSColor(white: 1.0, alpha: 1)
  }
  private var hiddenHoverBottomColor: NSColor {
    isDark ? NSColor(white: 0.27, alpha: 1) : NSColor(white: 0.90, alpha: 1)
  }
  private var hiddenBorderColor: NSColor {
    isDark ? NSColor.white.withAlphaComponent(0.12) : NSColor.black.withAlphaComponent(0.15)
  }
  private var revealedColor: NSColor {
    isDark ? NSColor(white: 0.10, alpha: 0.85) : NSColor(white: 0.93, alpha: 0.9)
  }
  private var revealedBorderColor: NSColor {
    isDark ? NSColor.white.withAlphaComponent(0.055) : NSColor.black.withAlphaComponent(0.08)
  }
  private var mineColor: NSColor {
    isDark ? NSColor(white: 0.88, alpha: 1) : NSColor(white: 0.20, alpha: 1)
  }
  private var textColor: NSColor { isDark ? .white : .black }
}

private final class CellAccessibilityElement: NSAccessibilityElement {
  weak var view: MineBoardView?
  let coordinate: Coordinate

  init(coordinate: Coordinate, view: MineBoardView) {
    self.coordinate = coordinate
    self.view = view
    super.init()
    setAccessibilityRole(.button)
    setAccessibilityEnabled(true)
    setAccessibilityParent(view)
  }

  override func accessibilityFrame() -> NSRect {
    let view = self.view
    let coordinate = self.coordinate
    return MainActor.assumeIsolated {
      guard let view, let window = view.window else { return .zero }
      return window.convertToScreen(view.convert(view.cellRect(at: coordinate), to: nil))
    }
  }

  override func accessibilityLabel() -> String? {
    let view = self.view
    let coordinate = self.coordinate
    return MainActor.assumeIsolated {
      view?.cellAccessibilityLabel(at: coordinate)
    }
  }

  override func accessibilityPerformPress() -> Bool {
    let view = self.view
    let coordinate = self.coordinate
    return MainActor.assumeIsolated {
      guard let view, view.board.contains(coordinate), let onReveal = view.onReveal else {
        return false
      }
      onReveal(coordinate)
      return true
    }
  }

  override func accessibilityCustomActions() -> [NSAccessibilityCustomAction]? {
    [
      NSAccessibilityCustomAction(
        name: "Toggle flag", target: self, selector: #selector(toggleFlagAction))
    ]
  }

  @objc private func toggleFlagAction() -> Bool {
    let view = self.view
    let coordinate = self.coordinate
    return MainActor.assumeIsolated {
      guard let view, view.board.contains(coordinate), let onFlag = view.onFlag else {
        return false
      }
      onFlag(coordinate)
      return true
    }
  }
}
