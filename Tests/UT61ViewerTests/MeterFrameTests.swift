import Testing
@testable import UT61Viewer

/// Real report captured from a UT61B+ in DC V showing 24.04 V.
private let dcVoltReport: [UInt8] = [
    0x13, 0xAB, 0xCD, 0x10, 0x02, 0x31, 0x20, 0x20, 0x32, 0x34, 0x2E, 0x30, 0x34,
    0x01, 0x02, 0x30, 0x30, 0x30, 0x03, 0x86, 0xEB,
] + [UInt8](repeating: 0, count: 43)

@Test func parsesRealDCVoltFrame() throws {
    let frame = try #require(MeterFrame.parse(dcVoltReport))
    #expect(frame.mode == 2)
    #expect(frame.range == 1)
    #expect(frame.display == "24.04")
    #expect(frame.value == 24.04)
    #expect(frame.unit == "V")
    #expect(frame.info.title == "DC Voltage")
}

@Test func rejectsReportWithoutHeader() {
    var bad = dcVoltReport
    bad[1] = 0x00
    #expect(MeterFrame.parse(bad) == nil)
    #expect(MeterFrame.parse([0x13, 0xAB, 0xCD]) == nil)
}

@Test func overloadHasNoNumericValue() throws {
    var ol = dcVoltReport
    ol.replaceSubrange(6..<13, with: Array("    OL ".utf8))
    let frame = try #require(MeterFrame.parse(ol))
    #expect(frame.display == "OL")
    #expect(frame.value == nil)
}

@Test func resistanceUnitFollowsRange() throws {
    var r = dcVoltReport
    r[4] = 6
    r[5] = 0x30 + 1
    #expect(try #require(MeterFrame.parse(r)).unit == "kΩ")
}

@Test func decimalsFollowTheMeterDisplay() {
    #expect(MeterFrame(mode: 2, range: 0, display: "0.002").decimals == 3)
    #expect(MeterFrame(mode: 2, range: 1, display: "24.04").decimals == 2)
    #expect(MeterFrame(mode: 2, range: 3, display: "1000").decimals == 0)
    #expect(MeterFrame(mode: 6, range: 0, display: "OL").decimals == nil)
}
