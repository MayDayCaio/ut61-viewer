import Foundation

/// One measurement frame returned by a UNI-T UT61B+/D+/E+ meter.
struct MeterFrame: Equatable {
    let mode: Int
    let range: Int
    /// Text exactly as the meter shows it (e.g. "24.04", "OL").
    let display: String

    var value: Double? { Double(display.replacingOccurrences(of: " ", with: "")) }

    /// Decimal places the meter is showing, so derived values use the same precision.
    var decimals: Int? {
        guard value != nil else { return nil }
        guard let dot = display.firstIndex(of: ".") else { return 0 }
        return display.distance(from: display.index(after: dot), to: display.endIndex)
    }

    var info: ModeInfo { ModeInfo.forMode(mode) }

    var unit: String {
        let units = info.units
        guard !units.isEmpty else { return "" }
        return units[min(max(range, 0), units.count - 1)]
    }

    /// Parses a raw 64-byte HID input report from the WCH CH9329 cable.
    /// Layout: [len] AB CD [n] [mode] [range] [7 ASCII display chars] ...
    static func parse(_ report: [UInt8]) -> MeterFrame? {
        guard report.count > 12, report[1] == 0xAB, report[2] == 0xCD else { return nil }
        let text = String(decoding: report[6..<13], as: UTF8.self)
            .trimmingCharacters(in: .whitespaces)
        return MeterFrame(mode: Int(report[4]), range: Int(report[5]) - 0x30, display: text)
    }
}

enum MeasureKind {
    case dc, ac, resistance, frequency, capacitance, temperature, other
}

struct ModeInfo {
    let title: String
    let kind: MeasureKind
    /// Unit per range code. A single entry means the unit does not depend on range.
    let units: [String]
    /// True when the unit prefix per range has not been checked against a real meter.
    let prefixUnverified: Bool

    static func forMode(_ mode: Int) -> ModeInfo {
        table[mode] ?? ModeInfo(title: "Mode \(mode)", kind: .other, units: [], prefixUnverified: true)
    }

    /// Every mode title, used to check that each one is translated.
    static var allTitles: Set<String> { Set(table.values.map(\.title)) }

    private static let table: [Int: ModeInfo] = [
        0: .init(title: "AC Voltage", kind: .ac, units: ["V"], prefixUnverified: false),
        1: .init(title: "AC Voltage", kind: .ac, units: ["mV"], prefixUnverified: false),
        2: .init(title: "DC Voltage", kind: .dc, units: ["V"], prefixUnverified: false),
        3: .init(title: "DC Voltage", kind: .dc, units: ["mV"], prefixUnverified: false),
        4: .init(title: "Frequency", kind: .frequency,
                 units: ["Hz", "Hz", "kHz", "kHz", "kHz", "MHz", "MHz"], prefixUnverified: true),
        5: .init(title: "Duty Cycle", kind: .frequency, units: ["%"], prefixUnverified: false),
        6: .init(title: "Resistance", kind: .resistance,
                 units: ["Ω", "kΩ", "kΩ", "kΩ", "MΩ", "MΩ"], prefixUnverified: true),
        7: .init(title: "Continuity", kind: .resistance, units: ["Ω"], prefixUnverified: false),
        8: .init(title: "Diode", kind: .dc, units: ["V"], prefixUnverified: false),
        9: .init(title: "Capacitance", kind: .capacitance,
                 units: ["nF", "nF", "µF", "µF", "µF", "mF", "mF"], prefixUnverified: true),
        10: .init(title: "Temperature", kind: .temperature, units: ["°C"], prefixUnverified: false),
        11: .init(title: "Temperature", kind: .temperature, units: ["°F"], prefixUnverified: false),
        12: .init(title: "DC Current", kind: .dc, units: ["µA"], prefixUnverified: false),
        13: .init(title: "AC Current", kind: .ac, units: ["µA"], prefixUnverified: false),
        14: .init(title: "DC Current", kind: .dc, units: ["mA"], prefixUnverified: false),
        15: .init(title: "AC Current", kind: .ac, units: ["mA"], prefixUnverified: false),
        16: .init(title: "DC Current", kind: .dc, units: ["A"], prefixUnverified: false),
        17: .init(title: "AC Current", kind: .ac, units: ["A"], prefixUnverified: false),
        18: .init(title: "hFE", kind: .other, units: [""], prefixUnverified: false),
        19: .init(title: "Live Wire", kind: .other, units: [""], prefixUnverified: false),
        20: .init(title: "NCV", kind: .other, units: [""], prefixUnverified: false),
        21: .init(title: "LoZ Voltage", kind: .ac, units: ["V"], prefixUnverified: false),
    ]
}
