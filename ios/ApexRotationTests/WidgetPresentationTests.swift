import SwiftUI
import WidgetKit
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
        let now = Date()
        let config = RotationConfig(maps: [.district, .stormPoint, .olympus],
                                    secondsPerMap: RotationConfig.defaultDuration,
                                    anchor: now.addingTimeInterval(-10044))
        let entry = RotationEntry(date: now, config: config)
        XCTAssertEqual(WidgetKind.allCases.map(\.family), [.systemSmall, .systemSmall, .systemMedium,
                                                          .systemMedium, .systemLarge, .systemLarge])
        for kind in WidgetKind.allCases {
            let size: CGSize
            switch kind.family {
            case .systemSmall: size = CGSize(width: 158, height: 158)
            case .systemMedium: size = CGSize(width: 338, height: 158)
            case .systemLarge: size = CGSize(width: 338, height: 354)
            default: return XCTFail("未预期的组件尺寸")
            }
            let view = RotationWidgetView(kind: kind, entry: entry)
            try render(view.environment(\.colorScheme, .dark), size: size, name: kind.rawValue + "-dark")
            try render(view.environment(\.colorScheme, .light), size: size, name: kind.rawValue + "-light")
            let narrow = CGSize(width: size.width - 20, height: size.height - 20)
            let longNames = RotationConfig(maps: [.kingsCanyon, .worldsEdge, .olympus],
                                           secondsPerMap: 46500, anchor: now.addingTimeInterval(-60))
            let compact = RotationWidgetView(kind: kind, entry: RotationEntry(date: now, config: longNames))
            try render(compact.environment(\.colorScheme, .dark), size: narrow, name: kind.rawValue + "-compact")
        }
    }

    @MainActor
    func testDashboardInBothThemesAndCompactSize() async throws {
        let start = try XCTUnwrap(Calendar.current.date(from: DateComponents(year: 2026, month: 12,
                                                                             day: 30, hour: 14)))
        let config = RotationConfig(maps: [.district, .stormPoint, .olympus],
                                    secondsPerMap: RotationConfig.defaultDuration, anchor: start)
        let view = Dashboard(config: config, now: start.addingTimeInterval(10044), openSettings: {}, toggleTheme: {})
        let size = CGSize(width: 390, height: 763)
        try render(view.environment(\.colorScheme, .dark), size: size, name: "Home-dark")
        try render(view.environment(\.colorScheme, .light), size: size, name: "Home-light")
        try render(view.environment(\.colorScheme, .dark), size: CGSize(width: 375, height: 647), name: "Home-SE")
    }

    @MainActor
    func testMapSelection() async throws {
        let maps = RotationConfig.sample.maps
        let current = MapPicker(maps: maps, selected: [.district], numbered: false) { _ in }
        let season = MapPicker(maps: MapEntry.allCases, selected: maps, numbered: true) { _ in }
        let view = VStack(spacing: 20) {
            current
            season
        }.padding(20)
        try render(view.background(Palette.dark.panel).environment(\.colorScheme, .dark),
                   size: CGSize(width: 390, height: 346), name: "MapPicker-dark")
        try render(view.background(Palette.light.panel).environment(\.colorScheme, .light),
                   size: CGSize(width: 390, height: 346), name: "MapPicker-light")
    }

    @MainActor
    func testCalibrationAndGalleryLayout() async throws {
        let size = CGSize(width: 390, height: 700)
        try render(CalibrationView(store: ConfigStore(), systemScheme: .light).environment(\.colorScheme, .dark),
                   size: size, name: "Calibration")
        for theme in [ThemeMode.light, .dark] {
            let gallery = WidgetGallery(config: .sample, theme: .constant(theme), systemScheme: .light)
            try render(gallery.environment(\.colorScheme, .dark), size: size, name: "Gallery-" + theme.rawValue)
            try render(gallery.environment(\.colorScheme, .light), size: size, name: "LightPage-" + theme.rawValue)
        }
    }

    @MainActor
    func testDefaultWidgetThemeWithOppositePageTheme() async throws {
        for system in [ColorScheme.light, .dark] {
            let gallery = WidgetGallery(config: .sample, theme: .constant(.system), systemScheme: system)
            try render(gallery.environment(\.colorScheme, system == .light ? .dark : .light),
                       size: CGSize(width: 390, height: 700),
                       name: system == .light ? "System-light" : "System-dark")
        }
    }

    @MainActor
    func testDurationWheelKeepsBothColumnsInSync() async throws {
        var value = 270
        let control = TimeWheel(field: .duration, minutes: Binding(get: { value }, set: { value = $0 }))
        let coordinator = control.makeCoordinator()
        let wheel = UIPickerView(frame: CGRect(x: 0, y: 0, width: 276, height: 180))
        wheel.dataSource = coordinator
        wheel.delegate = coordinator
        wheel.reloadAllComponents()
        XCTAssertEqual(wheel.numberOfComponents, 2)
        XCTAssertEqual(wheel.numberOfRows(inComponent: 0), 13)
        XCTAssertEqual(wheel.numberOfRows(inComponent: 1), 12)
        for (hour, minute, expected) in [(4, 6, 270), (0, 0, 5), (1, 0, 60), (12, 11, 775)] {
            wheel.selectRow(hour, inComponent: 0, animated: false)
            wheel.selectRow(minute, inComponent: 1, animated: false)
            coordinator.pickerView(wheel, didSelectRow: minute, inComponent: 1)
            XCTAssertEqual(value, expected)
        }
    }

    @MainActor
    func testRepeatedTimeFieldChangesKeepWheelInstancesAndSelection() async throws {
        let scene = try XCTUnwrap(UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first)
        let window = try XCTUnwrap(scene.windows.first(where: \.isKeyWindow))
        let draft = CalibrationDraft(config: nil, now: .now)
        func times(_ field: TimeField?) -> some View {
            CalibrationTimes(draft: .constant(draft), field: .constant(field))
                .frame(maxHeight: .infinity, alignment: .top)
                .animation(.easeInOut(duration: 0.24), value: field)
        }
        let host = UIHostingController(rootView: times(nil))
        let surface = try XCTUnwrap(host.view)
        surface.frame = CGRect(x: 0, y: 0, width: 346, height: 410)
        window.addSubview(surface)
        defer { surface.removeFromSuperview() }

        func wheels(in view: UIView) -> [UIPickerView] {
            if let wheel = view as? UIPickerView { return [wheel] }
            return view.subviews.flatMap { wheels(in: $0) }
        }

        surface.layoutIfNeeded()
        let original = wheels(in: surface)
        XCTAssertEqual(original.count, 2)
        let duration = try XCTUnwrap(original.first { $0.numberOfRows(inComponent: 0) == 13 })
        let sequence: [TimeField?] = [.duration, nil, .duration, .end, .duration, nil]
        for field in sequence {
            host.rootView = times(field)
            surface.layoutIfNeeded()
            try await Task.sleep(nanoseconds: 80_000_000)
            let live = wheels(in: surface)
            XCTAssertEqual(Set(live.map(ObjectIdentifier.init)), Set(original.map(ObjectIdentifier.init)))
            XCTAssertEqual(duration.bounds.height, 180, accuracy: 1)
            XCTAssertEqual(duration.selectedRow(inComponent: 0), 4)
            XCTAssertEqual(duration.selectedRow(inComponent: 1), 6)
        }
    }

    @MainActor
    func testExpandedTimeWheels() async throws {
        let now = try XCTUnwrap(Calendar.current.date(from: DateComponents(year: 2026, month: 12, day: 30,
                                                                          hour: 23, minute: 35)))
        var draft = CalibrationDraft(config: nil, now: now)
        draft.end = now.addingTimeInterval(2700)
        for width in [CGFloat(320), 390] {
            let scheme: ColorScheme = width == 320 ? .light : .dark
            let palette = Palette.forScheme(scheme)
            for field in [TimeField.end, .duration] {
                let view = CalibrationTimes(draft: .constant(draft), field: .constant(field))
                    .padding(.horizontal, 22)
                    .background(palette.panel)
                    .foregroundStyle(palette.ink)
                    .environment(\.colorScheme, scheme)
                try render(view, size: CGSize(width: width, height: 302),
                           name: (field == .end ? "End-" : "Duration-") + String(Int(width)))
            }
        }
    }

    @MainActor
    private func render(_ view: some View, size: CGSize, name: String) throws {
        // 时间进度条和滚轮使用系统控件，挂载到窗口后连同 SwiftUI 内容一起绘制。
        let scene = try XCTUnwrap(UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first)
        let window = try XCTUnwrap(scene.windows.first(where: \.isKeyWindow))
        let host = UIHostingController(rootView: view.frame(width: size.width, height: size.height).ignoresSafeArea())
        if #available(iOS 16.4, *) { host.safeAreaRegions = [] }
        let surface = try XCTUnwrap(host.view)
        surface.backgroundColor = .clear
        surface.frame = CGRect(origin: .zero, size: size)
        window.addSubview(surface)
        defer { host.view.removeFromSuperview() }
        surface.layoutIfNeeded()

        let format = UIGraphicsImageRendererFormat()
        format.scale = 2
        let image = UIGraphicsImageRenderer(size: size, format: format).image { _ in
            XCTAssertTrue(surface.drawHierarchy(in: surface.bounds, afterScreenUpdates: true), name)
        }
        XCTAssertEqual(image.size, size)
        let attachment = XCTAttachment(image: image)
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}
