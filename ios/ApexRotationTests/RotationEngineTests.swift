import XCTest
@testable import ApexRotation

final class RotationEngineTests: XCTestCase {
    private let maps: [MapEntry] = [.district, .stormPoint, .olympus]

    private func config(anchor: Date, seconds: Int = 3600) -> RotationConfig {
        RotationConfig(maps: maps, secondsPerMap: seconds, anchor: anchor)
    }

    func testSlotAtAnchorStartsFirstMap() {
        let anchor = Date(timeIntervalSince1970: 1_800_000_000)
        let slot = RotationEngine.slot(at: anchor, config: config(anchor: anchor))

        XCTAssertEqual(slot?.map, .district)
        XCTAssertEqual(slot?.start, anchor)
        XCTAssertEqual(slot?.end, anchor.addingTimeInterval(3600))
    }

    func testSecondSlot() {
        let anchor = Date(timeIntervalSince1970: 1_800_000_000)
        let now = anchor.addingTimeInterval(3600 + 600)
        let slot = RotationEngine.slot(at: now, config: config(anchor: anchor))

        XCTAssertEqual(slot?.map, .stormPoint)
        XCTAssertEqual(slot?.start, anchor.addingTimeInterval(3600))
    }

    func testRotationWrapsAround() {
        let anchor = Date(timeIntervalSince1970: 1_800_000_000)
        let now = anchor.addingTimeInterval(3 * 3600 + 60)
        let slot = RotationEngine.slot(at: now, config: config(anchor: anchor))

        XCTAssertEqual(slot?.map, .district)
        XCTAssertEqual(slot?.start, anchor.addingTimeInterval(3 * 3600))
    }

    func testBeforeAnchorUsesPreviousCycle() {
        let anchor = Date(timeIntervalSince1970: 1_800_000_000)
        let now = anchor.addingTimeInterval(-60)
        let slot = RotationEngine.slot(at: now, config: config(anchor: anchor))

        XCTAssertEqual(slot?.map, .olympus)
        XCTAssertEqual(slot?.start, anchor.addingTimeInterval(-3600))
    }

    func testUpcomingOrderAndSpacing() {
        let anchor = Date(timeIntervalSince1970: 1_800_000_000)
        let slots = RotationEngine.upcoming(at: anchor, config: config(anchor: anchor), count: 6)

        XCTAssertEqual(slots.map(\.map), maps + maps)
        for index in 1..<slots.count {
            XCTAssertEqual(slots[index].start, slots[index - 1].end)
        }
    }

    func testCalibrationRoundTrip() {
        let now = Date(timeIntervalSince1970: 1_800_000_000)
        let switchAt = now.addingTimeInterval(25 * 60)
        let anchor = RotationEngine.anchor(currentMapIndex: 1, nextSwitchAt: switchAt, secondsPerMap: 3600)

        let slot = RotationEngine.slot(at: now, config: config(anchor: anchor))

        XCTAssertEqual(slot?.map, .stormPoint)
        XCTAssertEqual(slot?.end, switchAt)
    }

    func testPlausibility() {
        let now = Date(timeIntervalSince1970: 1_800_000_000)

        XCTAssertTrue(
            RotationEngine.isPlausible(nextSwitchAt: now.addingTimeInterval(600), now: now, secondsPerMap: 3600)
        )
        XCTAssertFalse(
            RotationEngine.isPlausible(nextSwitchAt: now.addingTimeInterval(7200), now: now, secondsPerMap: 3600)
        )
        XCTAssertFalse(
            RotationEngine.isPlausible(nextSwitchAt: now.addingTimeInterval(-600), now: now, secondsPerMap: 3600)
        )
    }

    func testFloorDivHandlesNegatives() {
        XCTAssertEqual(RotationEngine.floorDiv(-1, 3600), -1)
        XCTAssertEqual(RotationEngine.floorDiv(-3600, 3600), -1)
        XCTAssertEqual(RotationEngine.floorDiv(-3601, 3600), -2)
        XCTAssertEqual(RotationEngine.floorDiv(0, 3600), 0)
        XCTAssertEqual(RotationEngine.floorDiv(3599, 3600), 0)
        XCTAssertEqual(RotationEngine.floorDiv(3600, 3600), 1)
    }

    func testProgressAndRemaining() {
        let anchor = Date(timeIntervalSince1970: 1_800_000_000)
        let slot = RotationEngine.slot(at: anchor.addingTimeInterval(1800), config: config(anchor: anchor))!

        XCTAssertEqual(slot.remaining(at: anchor.addingTimeInterval(1800)), 1800, accuracy: 0.001)
        XCTAssertEqual(slot.progress(at: anchor.addingTimeInterval(1800)), 0.5, accuracy: 0.001)
    }

    func testEndTimeMustBeInCurrentSlot() {
        let now = Date(timeIntervalSince1970: 1_800_000_000)
        let duration = RotationConfig.defaultDuration
        let last = now.addingTimeInterval(TimeInterval(duration))
        XCTAssertTrue(RotationEngine.isPlausible(nextSwitchAt: last, now: now, secondsPerMap: duration))
        XCTAssertFalse(RotationEngine.isPlausible(nextSwitchAt: now, now: now, secondsPerMap: duration))
        XCTAssertFalse(RotationEngine.isPlausible(nextSwitchAt: last.addingTimeInterval(1),
                                                   now: now, secondsPerMap: duration))
    }

    func testCalibrationDraftKeepsChosenEndAndValidatesDuration() throws {
        let now = try XCTUnwrap(Calendar.current.date(from: DateComponents(year: 2026, month: 12,
                                                                         day: 30, hour: 16, minute: 47)))
        var draft = CalibrationDraft(config: nil, now: now)
        XCTAssertNil(draft.configuration(at: now))
        draft.updateSeason(maps)
        draft.current = .stormPoint
        draft.end = now.addingTimeInterval(3600)
        draft.duration = 1800
        XCTAssertNil(draft.configuration(at: now))
        draft.duration = 3600
        let config = try XCTUnwrap(draft.configuration(at: now))
        let slot = try XCTUnwrap(RotationEngine.slot(at: now, config: config))
        XCTAssertEqual(slot.map, .stormPoint)
        XCTAssertEqual(slot.end, draft.end)
        draft.updateSeason([.district, .olympus])
        XCTAssertNil(draft.current)
        XCTAssertNil(draft.configuration(at: now))
    }

    func testWheelRangesAndMinuteSteps() {
        XCTAssertEqual(TimeField.end.minutes(hourRow: 0, minuteRow: 0), 0)
        XCTAssertEqual(TimeField.end.minutes(hourRow: 23, minuteRow: 59), 1439)
        XCTAssertEqual(TimeField.duration.minutes(hourRow: 0, minuteRow: 0), 5)
        XCTAssertEqual(TimeField.duration.minutes(hourRow: 4, minuteRow: 6), 270)
        for hour in 0..<TimeField.duration.hourCount {
            for minute in 0..<12 {
                let duration = TimeField.duration.minutes(hourRow: hour, minuteRow: minute)
                XCTAssertTrue(RotationConfig.durations.contains(duration * 60))
            }
        }
    }

    func testNextSwitchAfterMidnight() throws {
        let calendar = Calendar.current
        let now = try XCTUnwrap(calendar.date(from: DateComponents(year: 2026, month: 12, day: 30,
                                                                    hour: 23, minute: 59, second: 45)))
        let midnight = now.addingTimeInterval(15)
        let time = try XCTUnwrap(calendar.date(byAdding: .day, value: -1, to: midnight))
        XCTAssertEqual(RotationEngine.nextSwitch(for: time, now: now), midnight)
        XCTAssertEqual(TimeFormat.day(now, relativeTo: now), "今天")
        XCTAssertEqual(TimeFormat.day(midnight, relativeTo: now), "明天")
        XCTAssertEqual(TimeFormat.countdown(0.01), "00:00:01")
        XCTAssertEqual(TimeFormat.countdown(6156), "01:42:36")
    }
}
