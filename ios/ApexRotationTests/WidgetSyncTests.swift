import XCTest
@testable import ApexRotation

final class WidgetSyncTests: XCTestCase {
    func testOnlyCommonGroupsInStableOrder() {
        let app = ["group.test.5", "group.test.3", "group.test.1", "group.test.4", "group.test.2"]
        let widget = ["group.test.2", "group.test.1", "group.test.5", "group.test.6"]
        let expected = ["group.test.1", "group.test.2", "group.test.5"]
        XCTAssertEqual(AppGroups.ordered(app: app, widget: widget), expected)
        XCTAssertEqual(AppGroups.ordered(app: widget, widget: app), expected)
        XCTAssertEqual(AppGroups.ordered(app: app + [AppGroups.original], widget: widget + [AppGroups.original]),
                       [AppGroups.original] + expected)
        XCTAssertEqual(AppGroups.ordered(app: app, widget: []), [])
        XCTAssertEqual(AppGroups.ordered(app: app, widget: ["group.other"]), [])
        XCTAssertEqual(AppGroups.ordered(app: nil, widget: nil), [AppGroups.original])
        XCTAssertEqual(AppGroups.ordered(app: ["group.*", "group.", "group../x", "other"], widget: nil), [])
        let selection = AppGroups.select(expected) { $0 == expected[1] ? FileManager.default.temporaryDirectory : nil }
        XCTAssertEqual(selection?.group, expected[1])
        XCTAssertNil(AppGroups.select(expected) { _ in nil })
    }

    func testReadSignedGroupsAndProfileFallback() throws {
        // 使用合成的权限清单，避免保存个人描述文件或签名信息。
        let ids = ["group.test.b", "group.test.a"]
        let entitlements = ["com.apple.security.application-groups": ids]
        let xml = try PropertyListSerialization.data(fromPropertyList: entitlements, format: .xml, options: 0)
        let profile = try PropertyListSerialization.data(
            fromPropertyList: ["Entitlements": entitlements], format: .xml, options: 0
        )
        XCTAssertEqual(AppGroups.profileGroups(in: Data([1, 2]) + profile + Data([3, 4])), ids)
        XCTAssertNil(AppGroups.profileGroups(in: Data(profile.prefix(20))))

        // 一个 64 位头、一条签名加载指令和一个 XML 权限条目。
        var image = Data([0xcf, 0xfa, 0xed, 0xfe]) + Data(repeating: 0, count: 12)
        image += Data([1, 0, 0, 0, 16, 0, 0, 0]) + Data(repeating: 0, count: 8)
        image += Data([0x1d, 0, 0, 0, 16, 0, 0, 0, 48, 0, 0, 0])
        var length = UInt32(28 + xml.count).littleEndian
        withUnsafeBytes(of: &length) { image.append(contentsOf: $0) }
        for value: UInt32 in [0xfade0cc0, UInt32(28 + xml.count), 1, 5, 20, 0xfade7171, UInt32(8 + xml.count)] {
            var word = value.bigEndian
            withUnsafeBytes(of: &word) { image.append(contentsOf: $0) }
        }
        image += xml
        XCTAssertEqual(AppGroups.signedGroups(in: image), ids)
        for length in [0, 31, 32, 47, 48, image.count - 1] {
            XCTAssertNil(AppGroups.signedGroups(in: Data(image.prefix(length))))
        }
        image[64] = 0xff
        XCTAssertNil(AppGroups.signedGroups(in: image))
    }

    func testExchangeAndReceipts() throws {
        let root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: root) }
        let app = WidgetStorage(group: "group.test", root: root)
        let widget = WidgetStorage(group: "group.test", root: root)
        XCTAssertEqual(widget.read(), .failure(.missing))
        var config = RotationConfig.fallback
        let initial = try app.publish(config)
        XCTAssertEqual(widget.read(), .failure(.uncalibrated))
        widget.markSubmitted(initial, kind: .mediumSplit)
        XCTAssertTrue(app.submittedKinds(for: initial).isEmpty)
        config.maps = Array(config.maps.prefix(3).reversed())
        config.calibrated = true
        let first = try app.publish(config)
        let result = try widget.read().get().config
        XCTAssertEqual(result.maps, config.maps)
        XCTAssertTrue(app.submittedKinds(for: first).isEmpty)
        widget.markSubmitted(first, kind: .mediumSplit)
        XCTAssertEqual(app.submittedKinds(for: first), [.mediumSplit])
        XCTAssertEqual(result.anchor, config.anchor)
        XCTAssertEqual(result.secondsPerMap, config.secondsPerMap)
        XCTAssertEqual(try app.publish(config), first)
        let forced = try app.publish(config, force: true)
        XCTAssertNotEqual(forced, first)
        XCTAssertTrue(app.submittedKinds(for: forced).isEmpty)
        widget.markSubmitted(forced, kind: .mediumSplit)
        widget.markSubmitted(first, kind: .mediumSplit)
        XCTAssertEqual(app.submittedKinds(for: forced), [.mediumSplit])
        config.anchor = config.anchor.addingTimeInterval(900)
        XCTAssertNotEqual(try app.publish(config), forced)
        XCTAssertFalse(FileManager.default.fileExists(atPath: root.appendingPathComponent("rotation.json").path))
        try Data("{}".utf8).write(to: app.directory.appendingPathComponent("rotation.json"))
        XCTAssertEqual(widget.read(), .failure(.unreadable))
        config.secondsPerMap = 0
        XCTAssertThrowsError(try app.publish(config))
    }

    func testWidgetSwitchesAtExactBoundary() {
        var config = RotationConfig.fallback
        let now = config.anchor.addingTimeInterval(1234)
        let dates = RotationEngine.widgetDates(at: now, config: config)
        XCTAssertEqual(dates.first, now)
        XCTAssertEqual(dates[1], config.anchor.addingTimeInterval(16200))
        XCTAssertEqual(RotationEngine.slot(at: dates[1], config: config)?.map, config.maps[1])
        config.secondsPerMap = 300
        let short = RotationEngine.widgetDates(at: now, config: config)
        XCTAssertEqual(short.count, 12)
        XCTAssertEqual(short[1], config.anchor.addingTimeInterval(1500))
    }
}
