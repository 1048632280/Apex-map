import Foundation
import WidgetKit

struct RotationProvider: TimelineProvider {
    func placeholder(in context: Context) -> RotationEntry {
        .sample(at: .now)
    }

    func getSnapshot(in context: Context, completion: @escaping (RotationEntry) -> Void) {
        let storage = AppGroups.resolve()
        completion(RotationEntry.snapshot(at: .now, result: storage?.read() ?? .failure(.noGroup),
                                          preview: context.isPreview, theme: storage?.theme ?? .system))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<RotationEntry>) -> Void) {
        let now = Date()
        let storage = AppGroups.resolve()
        let theme = storage?.theme ?? .system
        let result = storage?.read() ?? .failure(.noGroup)
        if context.isPreview {
            completion(Timeline(entries: [.snapshot(at: now, result: result, preview: true, theme: theme)], policy: .never))
            return
        }
        switch result {
        case .success(let config):
            let entries = RotationEngine.widgetDates(at: now, config: config).map {
                RotationEntry(date: $0, config: config, theme: theme)
            }
            completion(Timeline(entries: entries, policy: .atEnd))
        case .failure:
            let entry = RotationEntry.snapshot(at: now, result: result, preview: false, theme: theme)
            completion(Timeline(entries: [entry], policy: .after(now.addingTimeInterval(900))))
        }
    }
}
