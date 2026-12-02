import Foundation

/// Relative (Δ) mode: difference between the live reading and a stored reference.
enum Relative {
    /// Formats `value - reference` like the meter display (dot decimal separator),
    /// with an explicit sign so a positive delta is not mistaken for an absolute value.
    static func delta(value: Double, reference: Double, decimals: Int?) -> String {
        let diff = value - reference
        let magnitude: String
        if let decimals {
            magnitude = String(format: "%.*f", decimals, abs(diff))
        } else {
            magnitude = String(format: "%g", abs(diff))
        }
        let isZero = Double(magnitude) == 0
        if isZero { return magnitude }
        return (diff > 0 ? "+" : "−") + magnitude
    }
}
