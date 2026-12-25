import SwiftUI

extension Metric {
  var display: (name: String, icon: String, color: Color) {
    switch self {
    case .cpu: ("CPU", "cpu", .teal)
    case .memory: ("内存", "memorychip", .indigo)
    case .gpu: ("GPU", "square.3.layers.3d", .orange)
    case .download: ("下载", "arrow.down", .blue)
    case .upload: ("上传", "arrow.up", .pink)
    }
  }

}
