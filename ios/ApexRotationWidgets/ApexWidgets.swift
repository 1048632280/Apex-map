import SwiftUI
import WidgetKit

private extension WidgetKind {
    var configuration: some WidgetConfiguration {
        StaticConfiguration(kind: rawValue, provider: RotationProvider()) { entry in
            if let scheme = entry.theme.colorScheme {
                RotationWidgetView(kind: self, entry: entry).environment(\.colorScheme, scheme)
            } else {
                RotationWidgetView(kind: self, entry: entry)
            }
        }
        .configurationDisplayName(name)
        .contentMarginsDisabled()
        .supportedFamilies([family])
    }
}

struct SmallCurrentWidget: Widget {
    var body: some WidgetConfiguration { WidgetKind.smallCurrent.configuration }
}

struct SmallCountdownWidget: Widget {
    var body: some WidgetConfiguration { WidgetKind.smallCountdown.configuration }
}

struct MediumSplitWidget: Widget {
    var body: some WidgetConfiguration { WidgetKind.mediumSplit.configuration }
}

struct MediumDualWidget: Widget {
    var body: some WidgetConfiguration { WidgetKind.mediumDual.configuration }
}

struct LargeListWidget: Widget {
    var body: some WidgetConfiguration { WidgetKind.largeList.configuration }
}

struct LargeOverlayWidget: Widget {
    var body: some WidgetConfiguration { WidgetKind.largeOverlay.configuration }
}

@main
struct ApexWidgetsBundle: WidgetBundle {
    var body: some Widget {
        SmallCurrentWidget()
        SmallCountdownWidget()
        MediumSplitWidget()
        MediumDualWidget()
        LargeListWidget()
        LargeOverlayWidget()
    }
}
