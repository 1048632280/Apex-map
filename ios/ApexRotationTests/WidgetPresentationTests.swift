import SwiftUI
import WidgetKit
import XCTest
@testable import ApexRotation

final class WidgetPresentationTests: XCTestCase {
    private func temporaryStorage() -> WidgetStorage {
        let root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        addTeardownBlock { try? FileManager.default.removeItem(at: root) }
        return WidgetStorage(group: "group.test", root: root)
    }

    func testFirstPreviewThenCalibrationAndDesktop() throws {
        let storage = temporaryStorage()
        let provider = RotationProvider(kind: .mediumSplit)
        var config = RotationConfig.fallback
        let date = config.anchor.addingTimeInterval(60)
        let initial = try storage.publish(config)
        let preview = provider.snapshot(at: date, storage: storage, preview: true)
        XCTAssertTrue(preview.sample)
        XCTAssertNil(preview.issue)
        provider.submit(at: date, storage: storage, preview: false) { timeline in
            XCTAssertEqual(timeline.entries.first?.issue, .uncalibrated)
            XCTAssertEqual(timeline.entries.first?.sample, false)
        }
        XCTAssertTrue(storage.submittedKinds(for: initial).isEmpty)

        config.calibrated = true
        config.maps.reverse()
        let revision = try storage.publish(config)
        let actual = provider.snapshot(at: date, storage: storage, preview: true)
        XCTAssertEqual(actual.current.map, config.maps[0])
        XCTAssertFalse(actual.sample)
        provider.submit(at: date, storage: storage, preview: true) { timeline in
            XCTAssertEqual(timeline.entries.first?.current.map, config.maps[0])
        }
        XCTAssertTrue(storage.submittedKinds(for: revision).isEmpty)
        provider.submit(at: date, storage: storage, preview: false) { timeline in
            XCTAssertTrue(storage.submittedKinds(for: revision).isEmpty)
            XCTAssertEqual(timeline.entries.count, 3)
            for (index, entry) in timeline.entries.enumerated() {
                XCTAssertNil(entry.issue)
                XCTAssertFalse(entry.sample)
                XCTAssertEqual(entry.current.map, config.maps[index])
                XCTAssertEqual(entry.upcoming.first?.map, config.maps[index + 1])
                XCTAssertEqual(entry.artwork(for: entry.current), config.maps[index].thumb)
            }
        }
        XCTAssertEqual(storage.submittedKinds(for: revision), [.mediumSplit])
        RotationProvider(kind: .smallNext).submit(at: date, storage: storage, preview: false) { _ in }
        XCTAssertEqual(storage.submittedKinds(for: revision), [.smallNext, .mediumSplit])
    }

    func testNoGroupIsOnlyIllustrativeInGallery() {
        let provider = RotationProvider(kind: .mediumSplit)
        XCTAssertTrue(provider.snapshot(at: .now, storage: nil, preview: true).sample)
        XCTAssertEqual(provider.snapshot(at: .now, storage: nil, preview: false).issue, .noGroup)
        provider.submit(at: .now, storage: nil, preview: false) { timeline in
            XCTAssertEqual(timeline.entries.first?.issue, .noGroup)
        }
    }

    @MainActor
    func testRenderAllStylesWithAndWithoutArtwork() async throws {
        guard #available(iOS 16.0, *) else { throw XCTSkip("系统不支持 ImageRenderer") }
        let storage = temporaryStorage()
        var config = RotationConfig.fallback
        config.calibrated = true
        let now = Date()
        config.anchor = now.addingTimeInterval(-600)

        // 验证全部六张地图的解码尺寸，避免将主 App 的全尺寸图带回扩展。
        var decodedBytes = 0
        for map in config.maps {
            let image = try XCTUnwrap(MapArt.image(for: map.thumb)?.cgImage)
            XCTAssertLessThanOrEqual(image.width, 480)
            decodedBytes += image.bytesPerRow * image.height
        }
        XCTAssertLessThan(decodedBytes, 4 * 1024 * 1024)
        for textOnly in [false, true] {
            let revision = try storage.publish(config, textOnly: textOnly)
            let payload = try storage.read().get()
            XCTAssertEqual(payload.revision, revision)
            let entry = RotationEntry.make(at: now, payload: payload)
            XCTAssertEqual(entry.artwork(for: entry.current) == nil, textOnly)
            XCTAssertEqual(entry.current.map, config.maps[0])
            XCTAssertEqual(entry.upcoming.first?.map, config.maps[1])
            for kind in WidgetKind.allCases {
                let size: CGSize
                switch kind {
                case .smallCurrent, .smallCountdown, .smallNext: size = CGSize(width: 158, height: 158)
                case .mediumSplit, .mediumDual: size = CGSize(width: 338, height: 158)
                case .largeList, .largeOverlay: size = CGSize(width: 338, height: 354)
                }
                let content = RotationWidgetView(kind: kind, entry: entry)
                    .frame(width: size.width, height: size.height)
                let renderer = ImageRenderer(content: content)
                renderer.scale = 1
                let result = try XCTUnwrap(renderer.uiImage, kind.rawValue)
                XCTAssertEqual(result.size, size)
            }
        }
    }
}
