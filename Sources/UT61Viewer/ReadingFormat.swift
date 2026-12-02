import Foundation

/// Formats values the way the meter shows them: a dot as decimal separator and no grouping,
/// so statistics match the main display whatever the system region is.
enum ReadingFormat {
    private static let locale = Locale(identifier: "en_US_POSIX")

    static func string(_ value: Double, decimals: Int?) -> String {
        guard let decimals else {
            return value.formatted(.number.precision(.significantDigits(1...5)).grouping(.never).locale(locale))
        }
        return value.formatted(.number.precision(.fractionLength(decimals)).grouping(.never).locale(locale))
    }
}
