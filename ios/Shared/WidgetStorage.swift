import Foundation

enum WidgetIssue: String, Error {
    case noGroup = "共享组不可用，请检查签名"
    case missing = "请打开 App 同步配置"
    case unreadable = "无法读取配置，请重新同步"
    case uncalibrated = "请在 App 中点「应用校准」"
}

// 沿用已安装组件的标识符，每种样式单独记录时间线进度。
enum WidgetKind: String, CaseIterable {
    case smallCurrent = "small_current"
    case smallCountdown = "small_countdown"
    case smallNext = "small_next"
    case mediumSplit = "medium_split"
    case mediumDual = "medium_dual"
    case largeList = "large_list"
    case largeOverlay = "large_overlay"

    var name: String {
        switch self {
        case .smallCurrent: return "当前地图"
        case .smallCountdown: return "只看倒计时"
        case .smallNext: return "下一张"
        case .mediumSplit: return "当前 + 下一张（分栏）"
        case .mediumDual: return "当前 + 下一张（整图）"
        case .largeList: return "大图 + 排程"
        case .largeOverlay: return "沉浸大图"
        }
    }
}

struct WidgetPayload: Equatable {
    let revision: UUID
    let config: RotationConfig
    let textOnly: Bool
}

/// 共享目录只用于传递排程。主 App 使用自己沙盒中的配置，不导入第三方共享目录的内容。
struct WidgetStorage {
    let group: String
    let root: URL

    var directory: URL { root.appendingPathComponent("com.apexmap.rotation", isDirectory: true) }
    private var snapshotURL: URL { directory.appendingPathComponent("rotation.json") }
    private func receiptURL(for kind: WidgetKind) -> URL {
        directory.appendingPathComponent("timeline-" + kind.rawValue)
    }

    // 仅传轮换计算必需的字段。地图名称和图片只使用本地内置资源。
    private struct Schedule: Codable, Equatable {
        let slugs: [String]
        let secondsPerMap: Int
        let anchor: Date
        let calibrated: Bool
        // 可选值兼容 0.1.2 写入的旧快照。
        let textOnly: Bool?

        init(_ config: RotationConfig, textOnly: Bool) {
            slugs = config.maps.map(\.slug)
            secondsPerMap = config.secondsPerMap
            anchor = config.anchor
            calibrated = config.calibrated
            self.textOnly = textOnly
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
    func publish(_ config: RotationConfig, textOnly: Bool = false, force: Bool = false) throws -> UUID {
        let schedule = Schedule(config, textOnly: textOnly)
        guard schedule.config != nil else { throw WidgetIssue.unreadable }
        if !force, let previous = try? readSnapshot(), previous.schedule == schedule {
            return previous.revision
        }
        let snapshot = Snapshot(revision: UUID(), schedule: schedule)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        try JSONEncoder().encode(snapshot).write(to: snapshotURL, options: .atomic)
        return snapshot.revision
    }

    func submittedKinds(for revision: UUID) -> [WidgetKind] {
        let expected = Data(revision.uuidString.utf8)
        return WidgetKind.allCases.filter {
            (try? Data(contentsOf: receiptURL(for: $0))) == expected
        }
    }

    /// 时间线交给系统之后才写回执，系统是否实际绘制没有回调。
    func markSubmitted(_ revision: UUID, kind: WidgetKind) {
        guard let snapshot = try? readSnapshot(), snapshot.revision == revision,
              snapshot.schedule.calibrated else { return }
        try? Data(revision.uuidString.utf8).write(to: receiptURL(for: kind), options: .atomic)
    }

    func read() -> Result<WidgetPayload, WidgetIssue> {
        do {
            let snapshot = try readSnapshot()
            guard let config = snapshot.schedule.config else { return .failure(.unreadable) }
            guard config.calibrated else { return .failure(.uncalibrated) }
            return .success(WidgetPayload(revision: snapshot.revision, config: config,
                                          textOnly: snapshot.schedule.textOnly ?? false))
        } catch CocoaError.fileReadNoSuchFile {
            return .failure(.missing)
        } catch {
            return .failure(.unreadable)
        }
    }
}
