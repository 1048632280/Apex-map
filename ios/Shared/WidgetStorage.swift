import Foundation

enum WidgetIssue: String, Error {
    case noGroup = "共享组不可用，请检查签名"
    case missing = "请打开 App 同步配置"
    case unreadable = "无法读取配置，请重新同步"
    case uncalibrated = "打开 App 校准"
}

/// 共享目录只用于传递排程。主 App 使用自己沙盒中的配置，不导入第三方共享目录的内容。
struct WidgetStorage {
    let group: String
    let root: URL

    var directory: URL { root.appendingPathComponent("com.apexmap.rotation", isDirectory: true) }
    private var snapshotURL: URL { directory.appendingPathComponent("rotation.json") }
    private var receiptURL: URL { directory.appendingPathComponent("widget-receipt") }

    // 仅传轮换计算必需的字段。地图名称和图片只使用本地内置资源。
    private struct Schedule: Codable, Equatable {
        let slugs: [String]
        let secondsPerMap: Int
        let anchor: Date
        let calibrated: Bool

        init(_ config: RotationConfig) {
            slugs = config.maps.map(\.slug)
            secondsPerMap = config.secondsPerMap
            anchor = config.anchor
            calibrated = config.calibrated
        }

        var config: RotationConfig? {
            guard (1...SeedMaps.entries.count).contains(slugs.count),
                  Set(slugs).count == slugs.count, (60...86400).contains(secondsPerMap),
                  (Date.distantPast...Date.distantFuture).contains(anchor) else { return nil }
            let maps = slugs.compactMap { slug in SeedMaps.entries.first { $0.slug == slug } }
            guard maps.count == slugs.count else { return nil }
            return RotationConfig(maps: maps, secondsPerMap: secondsPerMap, anchor: anchor,
                                  calibrated: calibrated, updatedAt: anchor)
        }
    }

    private struct Snapshot: Codable {
        let revision: UUID
        let schedule: Schedule
    }

    private func readSnapshot() throws -> Snapshot {
        let data = try Data(contentsOf: snapshotURL)
        return try JSONDecoder().decode(Snapshot.self, from: data)
    }

    // 相同排程复用回执，手动重新同步时才强制要求小组件再次确认。
    func publish(_ config: RotationConfig, force: Bool = false) throws -> UUID {
        let schedule = Schedule(config)
        guard schedule.config != nil else { throw WidgetIssue.unreadable }
        if !force, let previous = try? readSnapshot(), previous.schedule == schedule {
            return previous.revision
        }
        let snapshot = Snapshot(revision: UUID(), schedule: schedule)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        try JSONEncoder().encode(snapshot).write(to: snapshotURL, options: .atomic)
        return snapshot.revision
    }

    func wasRead(_ revision: UUID) -> Bool {
        (try? Data(contentsOf: receiptURL)) == Data(revision.uuidString.utf8)
    }

    /// 只有桌面时间线写回执，图库预览不算同步成功。
    func read(acknowledge: Bool) -> Result<RotationConfig, WidgetIssue> {
        do {
            let snapshot = try readSnapshot()
            guard let config = snapshot.schedule.config else { return .failure(.unreadable) }
            if acknowledge, !wasRead(snapshot.revision) {
                try? Data(snapshot.revision.uuidString.utf8).write(to: receiptURL, options: .atomic)
            }
            return config.calibrated ? .success(config) : .failure(.uncalibrated)
        } catch CocoaError.fileReadNoSuchFile {
            return .failure(.missing)
        } catch {
            return .failure(.unreadable)
        }
    }
}
