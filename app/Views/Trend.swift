import SwiftUI

struct Trend: View {
  let data: [Double]
  let color: Color
  let scale: Double
  var body: some View {
    Canvas { ctx, size in
      let step = size.width / CGFloat(Sampling.capacity - 1)
      var line = Path()
      let first = CGFloat(Sampling.capacity - data.count) * step
      for (i, v) in data.enumerated() {
        let p = CGPoint(
          x: first + CGFloat(i) * step, y: size.height * (1 - min(1, max(0, v / scale))))
        if i == 0 { line.move(to: p) } else { line.addLine(to: p) }
      }
      guard let end = line.currentPoint else { return }
      var area = line
      area.addLine(to: CGPoint(x: size.width, y: size.height))
      area.addLine(to: CGPoint(x: first, y: size.height))
      area.closeSubpath()
      ctx.fill(
        area,
        with: .linearGradient(
          Gradient(colors: [color.opacity(0.35), color.opacity(0.03)]), startPoint: .zero,
          endPoint: CGPoint(x: 0, y: size.height)))
      ctx.stroke(line, with: .color(color), lineWidth: 1.6)
      ctx.fill(
        Path(ellipseIn: CGRect(x: end.x - 2, y: end.y - 2, width: 4, height: 4)),
        with: .color(color))
    }
  }
}
