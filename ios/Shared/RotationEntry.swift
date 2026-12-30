import Foundation
import WidgetKit

struct RotationEntry: TimelineEntry {
    let date: Date
    let current: RotationSlot
    let upcoming: [RotationSlot]
    let theme: ThemeMode
    let issue: WidgetIssue?
    let isSample: Bool

    init(date: Date, config: RotationConfig, theme: ThemeMode = .system,
         issue: WidgetIssue? = nil, isSample: Bool = false) {
        // 配置在写入和读取时均已验证，时间线始终包含当前与后续三张地图。
        let slots = RotationEngine.upcoming(at: date, config: config, count: 4)
        self.date = date
        self.current = slots[0]
        self.upcoming = Array(slots.dropFirst())
        self.theme = theme
        self.issue = issue
        self.isSample = isSample
    }

    static func sample(at date: Date) -> RotationEntry {
        RotationEntry(date: date, config: .sample, isSample: true)
    }

    static func snapshot(at date: Date, result: Result<RotationConfig, WidgetIssue>,
                         preview: Bool, theme: ThemeMode = .system) -> RotationEntry {
        switch result {
        case .success(let config): return RotationEntry(date: date, config: config, theme: theme)
        case .failure(let issue):
            return preview ? .sample(at: date) : RotationEntry(date: date, config: .sample, issue: issue)
        }
    }
}
