import SwiftUI
import WidgetKit

// MARK: - 数据

struct RotationEntry: TimelineEntry {
    let date: Date
    let current: RotationSlot
    let upcoming: [RotationSlot]
    let issue: WidgetIssue?
}

extension RotationEntry {
    static func make(at date: Date, config: RotationConfig = .fallback, issue: WidgetIssue? = nil) -> RotationEntry {
        let slots = RotationEngine.upcoming(at: date, config: config, count: 4)
        let fallback = RotationSlot(map: SeedMaps.entries[0], start: date, end: date.addingTimeInterval(3600))
        return RotationEntry(date: date, current: slots.first ?? fallback,
                             upcoming: Array(slots.dropFirst()), issue: slots.isEmpty ? .unreadable : issue)
    }
}

struct RotationProvider: TimelineProvider {
    func placeholder(in context: Context) -> RotationEntry {
        .make(at: .now)
    }

    func getSnapshot(in context: Context, completion: @escaping (RotationEntry) -> Void) {
        switch load(acknowledge: false) {
        case .success(let config): completion(.make(at: .now, config: config))
        case .failure(let issue): completion(.make(at: .now, issue: issue))
        }
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<RotationEntry>) -> Void) {
        let now = Date()
        switch load(acknowledge: !context.isPreview) {
        case .success(let config):
            let entries = RotationEngine.widgetDates(at: now, config: config).map {
                RotationEntry.make(at: $0, config: config)
            }
            completion(Timeline(entries: entries, policy: .atEnd))
        case .failure(let issue):
            let entry = RotationEntry.make(at: now, issue: issue)
            completion(Timeline(entries: [entry], policy: .after(now.addingTimeInterval(900))))
        }
    }

    private func load(acknowledge: Bool) -> Result<RotationConfig, WidgetIssue> {
        guard let storage = AppGroups.resolve() else { return .failure(.noGroup) }
        return storage.read(acknowledge: acknowledge)
    }
}

// MARK: - 小组件

struct SmallCurrentWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "small_current", provider: RotationProvider()) { entry in
            if let issue = entry.issue {
                WidgetIssueView(issue: issue)
            } else {
                SmallCurrentView(entry: entry)
            }
        }
        .configurationDisplayName("当前地图")
        .description("地图大图、名称和剩余时间。")
        .supportedFamilies([.systemSmall])
    }
}

struct SmallCountdownWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "small_countdown", provider: RotationProvider()) { entry in
            if let issue = entry.issue {
                WidgetIssueView(issue: issue)
            } else {
                SmallCountdownView(entry: entry)
            }
        }
        .configurationDisplayName("只看倒计时")
        .description("超大数字，一眼看到还剩多久。")
        .supportedFamilies([.systemSmall])
    }
}

struct SmallNextWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "small_next", provider: RotationProvider()) { entry in
            if let issue = entry.issue {
                WidgetIssueView(issue: issue)
            } else {
                SmallNextView(entry: entry)
            }
        }
        .configurationDisplayName("下一张")
        .description("下一张地图的大图和切换时间。")
        .supportedFamilies([.systemSmall])
    }
}

struct MediumSplitWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "medium_split", provider: RotationProvider()) { entry in
            if let issue = entry.issue {
                WidgetIssueView(issue: issue)
            } else {
                MediumSplitView(entry: entry)
            }
        }
        .configurationDisplayName("当前 + 下一张（分栏）")
        .description("左边当前地图大图，右边下一张。")
        .supportedFamilies([.systemMedium])
    }
}

struct MediumDualWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "medium_dual", provider: RotationProvider()) { entry in
            if let issue = entry.issue {
                WidgetIssueView(issue: issue)
            } else {
                MediumDualView(entry: entry)
            }
        }
        .configurationDisplayName("当前 + 下一张（整图）")
        .description("一整张地图大图，左右分栏。")
        .supportedFamilies([.systemMedium])
    }
}

struct LargeListWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "large_list", provider: RotationProvider()) { entry in
            if let issue = entry.issue {
                WidgetIssueView(issue: issue)
            } else {
                LargeListView(entry: entry)
            }
        }
        .configurationDisplayName("大图 + 排程")
        .description("上方当前地图大图，下方接下来三张。")
        .supportedFamilies([.systemLarge])
    }
}

struct LargeOverlayWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "large_overlay", provider: RotationProvider()) { entry in
            if let issue = entry.issue {
                WidgetIssueView(issue: issue)
            } else {
                LargeOverlayView(entry: entry)
            }
        }
        .configurationDisplayName("沉浸大图")
        .description("整张大图，信息压在底部。")
        .supportedFamilies([.systemLarge])
    }
}

@main
struct ApexWidgetsBundle: WidgetBundle {
    var body: some Widget {
        SmallCurrentWidget()
        SmallCountdownWidget()
        SmallNextWidget()
        MediumSplitWidget()
        MediumDualWidget()
        LargeListWidget()
        LargeOverlayWidget()
    }
}
