import AppKit

extension NetworkLines {
  // A flipped drawing context puts y=0 at the top. The template follows
  // the menu bar appearance, including when the button is highlighted.
  func image() -> NSImage {
    let image = NSImage(size: NSSize(width: 96, height: 20), flipped: true) { rect in
      let attributes: [NSAttributedString.Key: Any] = [
        .font: NSFont.monospacedDigitSystemFont(ofSize: 9, weight: .semibold),
        .foregroundColor: NSColor.black,
      ]
      for (index, line) in [("↑", upload), ("↓", download)].enumerated() {
        let arrow = line.0 as NSString
        let text = line.1 as NSString
        let size = text.size(withAttributes: attributes)
        let x = rect.midX + 32 - size.width
        let y = CGFloat(index) * 10 + (10 - size.height) / 2
        arrow.draw(at: NSPoint(x: rect.midX - 32, y: y), withAttributes: attributes)
        text.draw(at: NSPoint(x: x, y: y), withAttributes: attributes)
      }
      return true
    }
    image.isTemplate = true
    return image
  }
}
