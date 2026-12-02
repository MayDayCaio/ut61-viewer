import AppKit
import SwiftUI

/// Keys and defaults shared by the settings window and the main window.
enum SettingsKey {
    static let chartWindow = "chartWindow"
    static let pollInterval = "pollInterval"
    static let floatOnTop = "floatOnTop"

    static let defaultChartWindow: Double = 120
    static let defaultPollInterval: Double = 0.25
}

/// UI language override. `system` follows the macOS language settings.
enum AppLanguage: String, CaseIterable, Identifiable {
    case system = ""
    case english = "en"
    case spanish = "es"
    case portugueseBrazil = "pt-BR"

    var id: String { rawValue }

    /// Native name, so people can find their language whatever the current one is.
    var nativeName: String {
        switch self {
        case .system: return ""
        case .english: return "English"
        case .spanish: return "Español"
        case .portugueseBrazil: return "Português (Brasil)"
        }
    }

    /// The override stored for this app only (not the global macOS setting).
    static var current: AppLanguage {
        guard let id = Bundle.main.bundleIdentifier,
              let langs = UserDefaults.standard.persistentDomain(forName: id)?["AppleLanguages"] as? [String],
              let first = langs.first
        else { return .system }
        return AppLanguage(rawValue: first) ?? .system
    }

    /// Stores the override. It takes effect the next time the app starts.
    func apply() {
        if self == .system {
            UserDefaults.standard.removeObject(forKey: "AppleLanguages")
        } else {
            UserDefaults.standard.set([rawValue], forKey: "AppleLanguages")
        }
    }

    static func relaunch() {
        let config = NSWorkspace.OpenConfiguration()
        config.createsNewApplicationInstance = true
        NSWorkspace.shared.openApplication(at: Bundle.main.bundleURL, configuration: config) { _, _ in
            DispatchQueue.main.async { NSApp.terminate(nil) }
        }
    }
}

struct SettingsView: View {
    @AppStorage(SettingsKey.chartWindow) private var chartWindow = SettingsKey.defaultChartWindow
    @AppStorage(SettingsKey.pollInterval) private var pollInterval = SettingsKey.defaultPollInterval
    @AppStorage(SettingsKey.floatOnTop) private var floatOnTop = false

    @State private var language = AppLanguage.current
    private let launchLanguage = AppLanguage.current

    var body: some View {
        Form {
            Section {
                Picker("Language", selection: $language) {
                    ForEach(AppLanguage.allCases) { lang in
                        if lang == .system {
                            Text("System default").tag(lang)
                        } else {
                            Text(verbatim: lang.nativeName).tag(lang)
                        }
                    }
                }
                .onChange(of: language) { _, new in new.apply() }

                if language != launchLanguage {
                    HStack {
                        Text("Restart UT61 Viewer to apply the new language.")
                            .font(.callout)
                            .foregroundStyle(.secondary)
                        Spacer()
                        Button("Restart Now") { AppLanguage.relaunch() }
                    }
                }
            }

            Section {
                Picker("Chart history", selection: $chartWindow) {
                    Text("30 seconds").tag(30.0)
                    Text("1 minute").tag(60.0)
                    Text("2 minutes").tag(120.0)
                    Text("5 minutes").tag(300.0)
                }
                Picker("Update rate", selection: $pollInterval) {
                    Text("4 times per second").tag(0.25)
                    Text("2 times per second").tag(0.5)
                    Text("Once per second").tag(1.0)
                }
                Toggle("Keep window on top", isOn: $floatOnTop)
            }
        }
        .formStyle(.grouped)
        .frame(width: 460)
        .fixedSize(horizontal: false, vertical: true)
    }
}

/// Gives SwiftUI access to the hosting NSWindow (macOS 14 has no `windowLevel` modifier).
struct WindowAccessor: NSViewRepresentable {
    let configure: (NSWindow) -> Void

    func makeNSView(context: Context) -> NSView {
        let view = NSView()
        DispatchQueue.main.async { if let window = view.window { configure(window) } }
        return view
    }

    func updateNSView(_ view: NSView, context: Context) {
        DispatchQueue.main.async { if let window = view.window { configure(window) } }
    }
}
