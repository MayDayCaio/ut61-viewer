import AppKit
import SwiftUI

enum AppInfo {
    static let repoURL = URL(string: "https://github.com/MayDayCaio/ut61-viewer")!
    static let latestReleaseAPI = URL(string: "https://api.github.com/repos/MayDayCaio/ut61-viewer/releases/latest")!

    static var version: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "1.0.0"
    }

    static func showAboutPanel() {
        let credits = NSMutableAttributedString(
            string: NSLocalizedString("Live viewer for UNI-T UT61B+/D+/E+ multimeters.", comment: "About panel") + "\n",
            attributes: [.font: NSFont.systemFont(ofSize: 11), .foregroundColor: NSColor.labelColor]
        )
        credits.append(NSAttributedString(
            string: repoURL.absoluteString,
            attributes: [.font: NSFont.systemFont(ofSize: 11), .link: repoURL]
        ))
        let paragraph = NSMutableParagraphStyle()
        paragraph.alignment = .center
        credits.addAttribute(.paragraphStyle, value: paragraph, range: NSRange(location: 0, length: credits.length))
        NSApp.orderFrontStandardAboutPanel(options: [.credits: credits])
        NSApp.activate()
    }
}

/// Checks GitHub Releases for a newer version. Only contacts api.github.com.
@MainActor
enum UpdateChecker {
    struct Release: Equatable {
        let version: String
        let url: URL
    }

    private static let lastCheckKey = "lastUpdateCheck"

    /// True when `remote` (e.g. "v1.2.0") is a higher version than `local` (e.g. "1.1.0").
    nonisolated static func isNewer(_ remote: String, than local: String) -> Bool {
        func parts(_ v: String) -> [Int]? {
            let trimmed = v.hasPrefix("v") ? String(v.dropFirst()) : v
            let numbers = trimmed.split(separator: ".").map { Int($0) }
            guard !numbers.isEmpty, !numbers.contains(nil) else { return nil }
            return numbers.compactMap { $0 }
        }
        guard let r = parts(remote), let l = parts(local) else { return false }
        for i in 0..<max(r.count, l.count) {
            let a = i < r.count ? r[i] : 0
            let b = i < l.count ? l[i] : 0
            if a != b { return a > b }
        }
        return false
    }

    nonisolated static func parseRelease(_ data: Data) throws -> Release {
        struct Payload: Decodable {
            let tag_name: String
            let html_url: URL
        }
        let payload = try JSONDecoder().decode(Payload.self, from: data)
        return Release(version: payload.tag_name, url: payload.html_url)
    }

    /// Silent check at launch, at most once a day, when enabled in Settings.
    static func checkAutomaticallyIfDue() {
        let d = UserDefaults.standard
        guard d.object(forKey: SettingsKey.checkForUpdates) as? Bool ?? true else { return }
        if let last = d.object(forKey: lastCheckKey) as? Date, Date().timeIntervalSince(last) < 86_400 { return }
        check(userInitiated: false)
    }

    static func check(userInitiated: Bool) {
        Task {
            do {
                var request = URLRequest(url: AppInfo.latestReleaseAPI)
                request.setValue("application/vnd.github+json", forHTTPHeaderField: "Accept")
                request.timeoutInterval = 15
                let (data, response) = try await URLSession.shared.data(for: request)
                UserDefaults.standard.set(Date(), forKey: lastCheckKey)
                let status = (response as? HTTPURLResponse)?.statusCode ?? 0
                // 404 means no release has been published yet.
                if status == 404 {
                    if userInitiated { showUpToDate() }
                    return
                }
                guard status == 200 else { throw URLError(.badServerResponse) }
                let release = try parseRelease(data)
                if isNewer(release.version, than: AppInfo.version) {
                    showUpdate(release)
                } else if userInitiated {
                    showUpToDate()
                }
            } catch {
                if userInitiated { showFailure() }
            }
        }
    }

    private static func showUpdate(_ release: Release) {
        let alert = NSAlert()
        let version = release.version.hasPrefix("v") ? String(release.version.dropFirst()) : release.version
        alert.messageText = String(format: NSLocalizedString("UT61 Viewer %@ is available", comment: "Update alert"), version)
        alert.informativeText = String(format: NSLocalizedString("You have version %@.", comment: "Update alert"), AppInfo.version)
        alert.addButton(withTitle: NSLocalizedString("Download", comment: "Update alert"))
        alert.addButton(withTitle: NSLocalizedString("Later", comment: "Update alert"))
        NSApp.activate()
        if alert.runModal() == .alertFirstButtonReturn {
            NSWorkspace.shared.open(release.url)
        }
    }

    private static func showUpToDate() {
        let alert = NSAlert()
        alert.messageText = NSLocalizedString("You're up to date", comment: "Update alert")
        alert.informativeText = String(format: NSLocalizedString("UT61 Viewer %@ is the latest version.", comment: "Update alert"), AppInfo.version)
        NSApp.activate()
        alert.runModal()
    }

    private static func showFailure() {
        let alert = NSAlert()
        alert.alertStyle = .warning
        alert.messageText = NSLocalizedString("Couldn't check for updates", comment: "Update alert")
        alert.informativeText = NSLocalizedString("Check your internet connection and try again.", comment: "Update alert")
        NSApp.activate()
        alert.runModal()
    }
}
