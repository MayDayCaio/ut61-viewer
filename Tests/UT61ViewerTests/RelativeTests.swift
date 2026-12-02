import Testing
@testable import UT61Viewer

@Test func deltaUsesMeterDecimalsAndSign() {
    #expect(Relative.delta(value: 24.19, reference: 24.04, decimals: 2) == "+0.15")
    #expect(Relative.delta(value: 23.94, reference: 24.04, decimals: 2) == "−0.10")
    #expect(Relative.delta(value: 1.5, reference: 1.5, decimals: 3) == "0.000")
}

@Test func deltaWithoutDecimalsFallsBack() {
    #expect(Relative.delta(value: 12, reference: 10, decimals: nil) == "+2")
}
