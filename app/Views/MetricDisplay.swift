import SwiftUI

extension Metric {
  var display: (name: String, icon: String, color: Color) {
    switch self {
    case .cpu: ("CPU", "cpu", .teal)
    case .memory: (Copy.memory, "memorychip", .indigo)
    case .gpu: ("GPU", "square.3.layers.3d", .orange)
    case .download: (Copy.download, "arrow.down", .blue)
    case .upload: (Copy.upload, "arrow.up", .pink)
    }
  }

}
