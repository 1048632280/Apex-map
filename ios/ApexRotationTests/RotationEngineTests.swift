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

    func testDayIncludesCurrentSlotAndExcludesUpperBoundary() {
        let now = Date(timeIntervalSince1970: 1_800_000_000)
        let schedule = config(anchor: now, seconds: 300)
        let aligned = RotationEngine.day(at: now, config: schedule)
        XCTAssertEqual(aligned.count, 288)
        XCTAssertEqual(aligned.first?.start, now)
        XCTAssertEqual(aligned.last?.end, now.addingTimeInterval(86400))
        let later = RotationEngine.day(at: now.addingTimeInterval(1), config: schedule)
        XCTAssertEqual(later.count, 289)
        XCTAssertEqual(later.last?.start, now.addingTimeInterval(86400))
        XCTAssertTrue(RotationEngine.day(at: now, config: config(anchor: now, seconds: 0)).isEmpty)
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
        XCTAssertEqual(TimeFormat.range(now, midnight), "23:59 – 次日 00:00")
        XCTAssertEqual(TimeFormat.countdown(0.01), "00:00:01")
        XCTAssertEqual(TimeFormat.countdown(6156), "01:42:36")
    }
}
