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
        XCTAssertEqual(selection?.root, FileManager.default.temporaryDirectory)
        XCTAssertNil(AppGroups.select(expected) { _ in nil })
    }

    func testReadSignedGroupsAndProfile() throws {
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

    func testPublishUpdateAndReadError() throws {
        let root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: root) }
        let app = WidgetStorage(root: root)
        let widget = WidgetStorage(root: root)
        XCTAssertEqual(widget.read(), .failure(.uncalibrated))
        let config = RotationConfig.sample
        XCTAssertTrue(try app.publish(config))
        XCTAssertEqual(try widget.read().get(), config)
        XCTAssertFalse(try app.publish(config))

        let updated = RotationConfig(maps: [.olympus, .district], secondsPerMap: 300, anchor: config.anchor)
        XCTAssertTrue(try app.publish(updated))
        XCTAssertEqual(try widget.read().get(), updated)
        try Data("{}".utf8).write(to: root.appendingPathComponent("com.apexmap.rotation/rotation.json"))
        XCTAssertEqual(widget.read(), .failure(.unreadable))
    }

    func testThemeUpdatesDoNotAlterRotation() throws {
        let root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: root) }
        let app = WidgetStorage(root: root)
        let widget = WidgetStorage(root: root)
        XCTAssertEqual(widget.theme, .system)
        XCTAssertTrue(try app.publish(.sample))
        for theme in [ThemeMode.dark, .light] {
            XCTAssertTrue(try app.publishTheme(theme))
            XCTAssertFalse(try app.publishTheme(theme))
            let snapshot = RotationEntry.snapshot(at: .now, result: widget.read(), preview: false, theme: widget.theme)
            XCTAssertEqual(snapshot.theme, theme)
            XCTAssertEqual(try widget.read().get(), .sample)
        }
    }

    func testConfigValidation() throws {
        let anchor = RotationConfig.sample.anchor
        let bad = [
            RotationConfig(maps: [], secondsPerMap: 300, anchor: anchor),
            RotationConfig(maps: [.district, .district], secondsPerMap: 600, anchor: anchor),
            RotationConfig(maps: [.district], secondsPerMap: 0, anchor: anchor),
            RotationConfig(maps: [.district], secondsPerMap: 301, anchor: anchor)
        ]
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        for config in bad {
            XCTAssertThrowsError(try SharedConfig.encode(config))
            let data = try encoder.encode(config)
            XCTAssertThrowsError(try SharedConfig.decode(data))
        }
    }

    func testWidgetSwitchesAtExactBoundary() {
        let config = RotationConfig.sample
        let now = config.anchor.addingTimeInterval(1234)
        let dates = RotationEngine.widgetDates(at: now, config: config)
        XCTAssertEqual(dates.first, now)
        XCTAssertEqual(dates[1], config.anchor.addingTimeInterval(16200))
        XCTAssertEqual(RotationEntry(date: dates[1], config: config).current.map, config.maps[1])
        let fast = RotationConfig(maps: config.maps, secondsPerMap: 300, anchor: config.anchor)
        let short = RotationEngine.widgetDates(at: now, config: fast)
        XCTAssertEqual(short.count, 12)
        XCTAssertEqual(short[1], config.anchor.addingTimeInterval(1500))
    }
}
