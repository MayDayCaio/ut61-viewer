import AppKit
import Foundation
import UniformTypeIdentifiers

struct Sample: Identifiable {
    let id: Int
    let date: Date
    let value: Double
}

@MainActor
final class MeterModel: ObservableObject {
    @Published private(set) var state: LinkState = .searching
    @Published private(set) var frame: MeterFrame?
    @Published private(set) var samples: [Sample] = []
    @Published var paused = false
    @Published private(set) var alarm: AlarmLevel = .ok

    /// Seconds of history kept in the chart.
    @Published var window: TimeInterval = 120 {
        didSet { trimSamples(now: Date()) }
    }

    private(set) var alarmConfig = AlarmConfig(enabled: false)

    private let hid = MeterHID()
    private var alarmTracker = AlarmTracker()
    private var defaultsObserver: NSObjectProtocol?
    private var log: [(Date, MeterFrame)] = []
    private var nextID = 0

    init() {
        hid.onReport = { [weak self] bytes in
            MainActor.assumeIsolated { self?.handle(bytes) }
        }
        hid.onState = { [weak self] state in
            MainActor.assumeIsolated { self?.state = state }
        }
        hid.start()
        applySettings()
        defaultsObserver = NotificationCenter.default.addObserver(
            forName: UserDefaults.didChangeNotification, object: nil, queue: .main
        ) { [weak self] _ in
            MainActor.assumeIsolated { self?.applySettings() }
        }
        if alarmConfig.enabled && alarmConfig.notify { AlarmAlert.requestPermission() }
    }

    /// Reads the user's settings. Called at launch and whenever they change.
    private func applySettings() {
        let d = UserDefaults.standard
        let chart = d.object(forKey: SettingsKey.chartWindow) as? Double ?? SettingsKey.defaultChartWindow
        if chart != window { window = chart }
        let poll = d.object(forKey: SettingsKey.pollInterval) as? Double ?? SettingsKey.defaultPollInterval
        if poll != hid.pollInterval { hid.pollInterval = poll }

        let config = AlarmConfig(
            enabled: d.bool(forKey: SettingsKey.alarmEnabled),
            low: d.bool(forKey: SettingsKey.alarmLowEnabled) ? d.double(forKey: SettingsKey.alarmLow) : nil,
            high: d.bool(forKey: SettingsKey.alarmHighEnabled) ? d.double(forKey: SettingsKey.alarmHigh) : nil,
            sound: d.object(forKey: SettingsKey.alarmSound) as? Bool ?? true,
            notify: d.object(forKey: SettingsKey.alarmNotify) as? Bool ?? true
        )
        if config != alarmConfig {
            alarmConfig = config
            alarmTracker.reset()
            alarm = .ok
            if let value = frame?.value { evaluateAlarm(value) }
        }
    }

    /// The limit that the current alarm crossed, formatted with the unit.
    var alarmLimitText: String? {
        let unit = frame?.unit ?? ""
        switch alarm {
        case .ok: return nil
        case .below: return alarmConfig.low.map { "\(Self.format($0)) \(unit)" }
        case .above: return alarmConfig.high.map { "\(Self.format($0)) \(unit)" }
        }
    }

    static func format(_ v: Double) -> String {
        v.formatted(.number.precision(.significantDigits(1...5)))
    }

    private func evaluateAlarm(_ value: Double) {
        if let fired = alarmTracker.update(value, config: alarmConfig) {
            alarm = alarmTracker.level
            let reading = "\(frame?.display ?? Self.format(value)) \(frame?.unit ?? "")"
            AlarmAlert.fire(fired, reading: reading, limit: alarmLimitText ?? "", config: alarmConfig)
        } else if alarm != alarmTracker.level {
            alarm = alarmTracker.level
        }
    }

    var minValue: Double? { samples.map(\.value).min() }
    var maxValue: Double? { samples.map(\.value).max() }
    var average: Double? {
        samples.isEmpty ? nil : samples.map(\.value).reduce(0, +) / Double(samples.count)
    }

    func resetStats() {
        samples.removeAll()
    }

    private func handle(_ bytes: [UInt8]) {
        guard !paused, let new = MeterFrame.parse(bytes) else { return }
        // A different mode or unit makes old samples incomparable.
        if let old = frame, old.mode != new.mode || old.unit != new.unit {
            samples.removeAll()
            alarmTracker.reset()
            alarm = .ok
        }
        let now = Date()
        frame = new
        log.append((now, new))
        if let value = new.value {
            samples.append(Sample(id: nextID, date: now, value: value))
            nextID += 1
            evaluateAlarm(value)
        }
        trimSamples(now: now)
    }

    private func trimSamples(now: Date) {
        let cutoff = now.addingTimeInterval(-window)
        if let first = samples.firstIndex(where: { $0.date >= cutoff }), first > 0 {
            samples.removeFirst(first)
        }
    }

    func exportCSV() {
        let panel = NSSavePanel()
        panel.allowedContentTypes = [.commaSeparatedText]
        panel.nameFieldStringValue = "ut61-\(Self.fileStamp.string(from: Date())).csv"
        guard panel.runModal() == .OK, let url = panel.url else { return }
        var csv = "time,mode,value,unit\n"
        let iso = ISO8601DateFormatter()
        iso.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        for (date, f) in log {
            csv += "\(iso.string(from: date)),\(f.info.title),\(f.display),\(f.unit)\n"
        }
        try? csv.write(to: url, atomically: true, encoding: .utf8)
    }

    private static let fileStamp: DateFormatter = {
        let f = DateFormatter()
        f.dateFormat = "yyyyMMdd-HHmmss"
        return f
    }()
}
