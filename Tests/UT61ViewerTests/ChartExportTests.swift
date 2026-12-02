import Foundation
import SwiftUI
import Testing
@testable import UT61Viewer

@MainActor
@Test func chartExportRendersAnImage() throws {
    let now = Date()
    let samples = (0..<20).map { Sample(id: $0, date: now.addingTimeInterval(Double($0)), value: sin(Double($0))) }
    let view = ChartExportView(title: "UT61 Viewer · DC Voltage", subtitle: "test",
                               samples: samples, unit: "V", accent: .teal)
    let renderer = ImageRenderer(content: view)
    renderer.scale = 1
    let image = try #require(renderer.nsImage)
    #expect(image.size.width == 1100)
    #expect(image.size.height > 400)
}
