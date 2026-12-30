import Foundation
import WidgetKit

struct RotationProvider: TimelineProvider {
    func placeholder(in context: Context) -> RotationEntry {
        .sample(at: .now)
    }

    func getSnapshot(in context: Context, completion: @escaping (RotationEntry) -> Void) {
        completion(RotationEntry.snapshot(at: .now, result: load(), preview: context.isPreview))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<RotationEntry>) -> Void) {
        let now = Date()
        let result = load()
        if context.isPreview {
            completion(Timeline(entries: [.snapshot(at: now, result: result, preview: true)], policy: .never))
            return
        }
        switch result {
        case .success(let config):
            let entries = RotationEngine.widgetDates(at: now, config: config).map {
                RotationEntry(date: $0, config: config)
            }
            completion(Timeline(entries: entries, policy: .atEnd))
        case .failure:
            let entry = RotationEntry.snapshot(at: now, result: result, preview: false)
            completion(Timeline(entries: [entry], policy: .after(now.addingTimeInterval(900))))
        }
    }

    private func load() -> Result<RotationConfig, WidgetIssue> {
        AppGroups.resolve()?.read() ?? .failure(.noGroup)
    }
}
