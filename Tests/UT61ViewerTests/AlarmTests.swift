import Testing
@testable import UT61Viewer

private let limits = AlarmConfig(enabled: true, low: 3.2, high: 4.2)

@Test func evaluatesAgainstLimits() {
    #expect(limits.evaluate(3.7) == .ok)
    #expect(limits.evaluate(3.1) == .below)
    #expect(limits.evaluate(4.3) == .above)
    #expect(limits.evaluate(3.2) == .ok)
    #expect(limits.evaluate(4.2) == .ok)
}

@Test func disabledOrMissingLimitsNeverAlarm() {
    #expect(AlarmConfig(enabled: false, low: 3.2, high: 4.2).evaluate(100) == .ok)
    #expect(AlarmConfig(enabled: true, low: nil, high: nil).evaluate(100) == .ok)
    #expect(AlarmConfig(enabled: true, low: nil, high: 5).evaluate(-100) == .ok)
}

@Test func firesOnlyWhenEnteringAnAlarmLevel() {
    var tracker = AlarmTracker()
    #expect(tracker.update(3.7, config: limits) == nil)
    #expect(tracker.update(4.5, config: limits) == .above)
    #expect(tracker.update(4.6, config: limits) == nil)
    #expect(tracker.level == .above)
    #expect(tracker.update(3.0, config: limits) == .below)
    #expect(tracker.update(3.7, config: limits) == nil)
    #expect(tracker.level == .ok)
    #expect(tracker.update(4.5, config: limits) == .above)
}

@Test func resetClearsTheAlarmWithoutFiring() {
    var tracker = AlarmTracker()
    _ = tracker.update(4.5, config: limits)
    tracker.reset()
    #expect(tracker.level == .ok)
    #expect(tracker.update(4.5, config: limits) == .above)
}
