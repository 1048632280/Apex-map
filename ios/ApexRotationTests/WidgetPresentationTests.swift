import SwiftUI
import XCTest
@testable import ApexRotation

final class WidgetPresentationTests: XCTestCase {
    func testGalleryUsesSamplesOnlyWhenNoRealData() throws {
        let now = Date()
        let root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: root) }
        let storage = WidgetStorage(root: root)
        for issue in [WidgetIssue.noGroup, .uncalibrated, .unreadable] {
            let gallery = RotationEntry.snapshot(at: now, result: .failure(issue), preview: true)
            XCTAssertTrue(gallery.isSample)
            XCTAssertNil(gallery.issue)
            let desktop = RotationEntry.snapshot(at: now, result: .failure(issue), preview: false)
            XCTAssertFalse(desktop.isSample)
            XCTAssertEqual(desktop.issue, issue)
        }

        let config = RotationConfig(maps: [.olympus, .worldsEdge], secondsPerMap: 600,
                                    anchor: now.addingTimeInterval(-60))
        XCTAssertTrue(try storage.publish(config))
        for preview in [true, false] {
            let entry = RotationEntry.snapshot(at: now, result: storage.read(), preview: preview)
            XCTAssertFalse(entry.isSample)
            XCTAssertNil(entry.issue)
            XCTAssertEqual(entry.current.map, .olympus)
            XCTAssertEqual(entry.upcoming.map(\.map), [.worldsEdge, .olympus, .worldsEdge])
        }
    }

    func testMapAssetsAndWidgetMemoryBudget() throws {
        XCTAssertEqual(MapEntry.district.name, "电力区")
        XCTAssertNotNil(UIImage(named: "apex-icon-192"))
        var decodedBytes = 0
        for map in MapEntry.allCases {
            XCTAssertNotNil(MapArt.image(for: map.art))
            let image = try XCTUnwrap(MapArt.image(for: map.thumb)?.cgImage)
            XCTAssertLessThanOrEqual(image.width, 480)
            decodedBytes += image.bytesPerRow * image.height
        }
        XCTAssertLessThan(decodedBytes, 4 * 1024 * 1024)
    }

    @MainActor
    func testAllWidgetStyles() async throws {
        guard #available(iOS 16.0, *) else { throw XCTSkip("系统不支持 ImageRenderer") }
        let entry = RotationEntry(date: .now, config: .sample)
        XCTAssertEqual(WidgetKind.allCases.count, 7)
        for kind in WidgetKind.allCases {
            let size: CGSize
            switch kind {
            case .smallCurrent, .smallCountdown, .smallNext: size = CGSize(width: 158, height: 158)
            case .mediumSplit, .mediumDual: size = CGSize(width: 338, height: 158)
            case .largeList, .largeOverlay: size = CGSize(width: 338, height: 354)
            }
            let view = RotationWidgetView(kind: kind, entry: entry)
            try render(view, size: size, name: kind.rawValue)
        }
    }

    @MainActor
    func testDashboardInBothThemesAndCompactSize() async throws {
        guard #available(iOS 16.0, *) else { throw XCTSkip("系统不支持 ImageRenderer") }
        let start = try XCTUnwrap(Calendar.current.date(from: DateComponents(year: 2026, month: 12,
                                                                             day: 30, hour: 14)))
        let config = RotationConfig(maps: [.district, .stormPoint, .olympus],
                                    secondsPerMap: RotationConfig.defaultDuration, anchor: start)
        let view = Dashboard(config: config, now: start.addingTimeInterval(10044), open: { _ in }, toggleTheme: {})
        let size = CGSize(width: 390, height: 763)
        try render(view.environment(\.colorScheme, .dark), size: size, name: "Home-dark")
        try render(view.environment(\.colorScheme, .light), size: size, name: "Home-light")
        try render(view.environment(\.colorScheme, .dark), size: CGSize(width: 375, height: 647), name: "Home-SE")
    }

    @available(iOS 16.0, *)
    @MainActor
    private func render(_ view: some View, size: CGSize, name: String) throws {
        let renderer = ImageRenderer(content: view.frame(width: size.width, height: size.height))
        renderer.scale = 2
        let image = try XCTUnwrap(renderer.uiImage, name)
        XCTAssertEqual(image.size, size)
        let attachment = XCTAttachment(image: image)
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}
