import SwiftUI

/// Reading shown in the macOS menu bar.
struct MenuBarLabel: View {
    @ObservedObject var model: MeterModel

    var body: some View {
        HStack(spacing: 4) {
            Image(systemName: model.alarm == .ok ? "gauge.with.needle" : "exclamationmark.triangle.fill")
            Text(verbatim: text).monospacedDigit()
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel(Text(verbatim: model.alarm == .ok ? text
            : "\(NSLocalizedString(model.alarm == .above ? "Above limit" : "Below limit", comment: "")): \(text)"))
    }

    private var text: String {
        guard model.state == .live || model.paused, let frame = model.frame, let main = model.mainText else { return "—" }
        let value = model.reference == nil ? main : "Δ\(main)"
        return frame.unit.isEmpty ? value : "\(value) \(frame.unit)"
    }
}

/// Menu that opens from the menu bar reading.
struct MenuBarContent: View {
    @EnvironmentObject private var model: MeterModel
    @Environment(\.openWindow) private var openWindow

    var body: some View {
        if let frame = model.frame {
            Text(verbatim: "\(NSLocalizedString(frame.info.title, comment: "Mode title")): \(frame.display) \(frame.unit)")
        } else {
            Text("No reading")
        }
        Text(StatusPill.text(for: model.state))
        if model.alarm != .ok, let limit = model.alarmLimitText {
            Text(verbatim: "⚠︎ \(NSLocalizedString(model.alarm == .above ? "Above limit" : "Below limit", comment: "")) (\(limit))")
        }

        Divider()

        Button("Open UT61 Viewer") {
            openWindow(id: "main")
            NSApp.activate()
        }
        Button("Mini Window") {
            MiniPanel.shared.show(model: model) {
                openWindow(id: "main")
                NSApp.activate()
            }
        }
        Button(model.paused ? "Resume" : "Hold") { model.paused.toggle() }
        SettingsLink { Text("Settings…") }
            .keyboardShortcut(",")

        Divider()

        Button("About UT61 Viewer") { AppInfo.showAboutPanel() }
        Button("Quit UT61 Viewer") { NSApp.terminate(nil) }
            .keyboardShortcut("q")
    }
}
