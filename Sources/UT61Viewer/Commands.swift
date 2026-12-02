import SwiftUI

/// "Meter" menu in the macOS menu bar, so every action has a menu item and a shortcut.
struct MeterCommands: Commands {
    @ObservedObject var model: MeterModel
    @Environment(\.openWindow) private var openWindow

    var body: some Commands {
        CommandGroup(replacing: .appInfo) {
            Button("About UT61 Viewer") { AppInfo.showAboutPanel() }
            Button("Check for Updates…") { UpdateChecker.check(userInitiated: true) }
        }

        CommandMenu("Meter") {
            // Space is bound on the window button only: as a menu shortcut it would steal
            // spaces typed in text fields and save panels.
            Button(model.paused ? "Resume" : "Hold") { model.paused.toggle() }
            Button(model.reference == nil ? "Relative" : "Exit Relative") { model.toggleRelative() }
                .keyboardShortcut("d")
                .disabled(model.frame?.value == nil && model.reference == nil)
            Button("Reset Statistics") { model.resetStats() }
                .keyboardShortcut("r")

            Divider()

            Button("Mini Window") {
                MiniPanel.shared.show(model: model) {
                    openWindow(id: "main")
                    NSApp.activate()
                }
            }
            .keyboardShortcut("m", modifiers: [.command, .shift])

            Divider()

            Button("Export CSV…") { model.exportCSV() }
                .keyboardShortcut("s")
            Button("Export Chart Image…") { model.exportChartImage() }
                .keyboardShortcut("e")
                .disabled(model.samples.count < 2)
        }
    }
}

/// Image written by "Export Chart Image…".
struct ChartExportView: View {
    let title: String
    let subtitle: String
    let samples: [Sample]
    let unit: String
    let accent: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(verbatim: title)
                .font(.system(size: 22, weight: .semibold))
                .foregroundStyle(.white)
            Text(verbatim: subtitle)
                .font(.system(size: 13))
                .foregroundStyle(.secondary)
            SamplesChart(samples: samples, unit: unit, accent: accent)
                .frame(height: 420)
                .padding(.top, 12)
        }
        .padding(32)
        .frame(width: 1100)
        .background(Color(white: 0.08))
        .environment(\.colorScheme, .dark)
    }
}
