import Foundation
import WidgetKit
#if WIDGET_TEST_HOST
@testable import ApexRotation
#endif

struct RotationEntry: TimelineEntry {
    let date: Date
    let current: RotationSlot
    let upcoming: [RotationSlot]
    let issue: WidgetIssue?
    let textOnly: Bool
    let sample: Bool

    static func make(at date: Date, payload: WidgetPayload? = nil, issue: WidgetIssue? = nil) -> RotationEntry {
        let slots = RotationEngine.upcoming(at: date, config: payload?.config ?? .fallback, count: 4)
        let fallback = RotationSlot(map: SeedMaps.entries[0], start: date, end: date.addingTimeInterval(3600))
        return RotationEntry(date: date, current: slots.first ?? fallback, upcoming: Array(slots.dropFirst()),
                             issue: slots.isEmpty ? .unreadable : issue, textOnly: payload?.textOnly ?? false,
                             sample: payload == nil && issue == nil)
    }

    // 小组件沿用同一张地图的轻量图，避免每个未来条目都解码主 App 的原图。
    func artwork(for slot: RotationSlot?) -> String? {
        textOnly ? nil : slot?.map.thumb
    }
}

struct RotationProvider: TimelineProvider {
    let kind: WidgetKind

    func placeholder(in context: Context) -> RotationEntry {
        .make(at: .now)
    }

    func getSnapshot(in context: Context, completion: @escaping (RotationEntry) -> Void) {
        completion(snapshot(at: .now, storage: AppGroups.resolve(), preview: context.isPreview))
    }

    func snapshot(at now: Date, storage: WidgetStorage?, preview: Bool) -> RotationEntry {
        switch storage?.read() ?? .failure(.noGroup) {
        case .success(let payload):
            return .make(at: now, payload: payload)
        case .failure(let issue):
            // 组件库会缓存首次快照，未完成校准时也要展示样式。桌面不显示示例排程。
            return .make(at: now, issue: preview ? nil : issue)
        }
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<RotationEntry>) -> Void) {
        submit(at: .now, storage: AppGroups.resolve(), preview: context.isPreview, completion: completion)
    }

    func submit(at now: Date, storage: WidgetStorage?, preview: Bool,
                completion: (Timeline<RotationEntry>) -> Void) {
        if preview {
            completion(Timeline(entries: [snapshot(at: now, storage: storage, preview: true)], policy: .never))
            return
        }
        switch storage?.read() ?? .failure(.noGroup) {
        case .success(let payload):
            let entries = RotationEngine.widgetDates(at: now, config: payload.config).map {
                RotationEntry.make(at: $0, payload: payload)
            }
            completion(Timeline(entries: entries, policy: .atEnd))
            storage?.markSubmitted(payload.revision, kind: kind)
        case .failure(let issue):
            let entry = RotationEntry.make(at: now, issue: issue)
            completion(Timeline(entries: [entry], policy: .after(now.addingTimeInterval(300))))
        }
    }
}
