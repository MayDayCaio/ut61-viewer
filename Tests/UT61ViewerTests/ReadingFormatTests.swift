import Testing
@testable import UT61Viewer

@Test func usesTheMetersDecimalSeparatorWhateverTheRegion() {
    #expect(ReadingFormat.string(0, decimals: 3) == "0.000")
    #expect(ReadingFormat.string(-1.5, decimals: 2) == "-1.50")
    #expect(ReadingFormat.string(1234.5, decimals: 1) == "1234.5")
}

@Test func fallsBackToSignificantDigitsWithoutDecimals() {
    #expect(ReadingFormat.string(0.000568181, decimals: nil) == "0.00056818")
    #expect(ReadingFormat.string(12, decimals: nil) == "12")
}
