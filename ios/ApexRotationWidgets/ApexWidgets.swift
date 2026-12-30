import SwiftUI
import WidgetKit

// MARK: - 小组件

struct SmallCurrentWidget: Widget {
    var body: some WidgetConfiguration {
        let kind = WidgetKind.smallCurrent
        return StaticConfiguration(kind: kind.rawValue, provider: RotationProvider()) { entry in
            RotationWidgetView(kind: kind, entry: entry)
        }
        .configurationDisplayName(kind.name)
        .contentMarginsDisabled()
        .supportedFamilies([.systemSmall])
    }
}

struct SmallCountdownWidget: Widget {
    var body: some WidgetConfiguration {
        let kind = WidgetKind.smallCountdown
        return StaticConfiguration(kind: kind.rawValue, provider: RotationProvider()) { entry in
            RotationWidgetView(kind: kind, entry: entry)
        }
        .configurationDisplayName(kind.name)
        .contentMarginsDisabled()
        .supportedFamilies([.systemSmall])
    }
}

struct SmallNextWidget: Widget {
    var body: some WidgetConfiguration {
        let kind = WidgetKind.smallNext
        return StaticConfiguration(kind: kind.rawValue, provider: RotationProvider()) { entry in
            RotationWidgetView(kind: kind, entry: entry)
        }
        .configurationDisplayName(kind.name)
        .contentMarginsDisabled()
        .supportedFamilies([.systemSmall])
    }
}

struct MediumSplitWidget: Widget {
    var body: some WidgetConfiguration {
        let kind = WidgetKind.mediumSplit
        return StaticConfiguration(kind: kind.rawValue, provider: RotationProvider()) { entry in
            RotationWidgetView(kind: kind, entry: entry)
        }
        .configurationDisplayName(kind.name)
        .contentMarginsDisabled()
        .supportedFamilies([.systemMedium])
    }
}

struct MediumDualWidget: Widget {
    var body: some WidgetConfiguration {
        let kind = WidgetKind.mediumDual
        return StaticConfiguration(kind: kind.rawValue, provider: RotationProvider()) { entry in
            RotationWidgetView(kind: kind, entry: entry)
        }
        .configurationDisplayName(kind.name)
        .contentMarginsDisabled()
        .supportedFamilies([.systemMedium])
    }
}

struct LargeListWidget: Widget {
    var body: some WidgetConfiguration {
        let kind = WidgetKind.largeList
        return StaticConfiguration(kind: kind.rawValue, provider: RotationProvider()) { entry in
            RotationWidgetView(kind: kind, entry: entry)
        }
        .configurationDisplayName(kind.name)
        .contentMarginsDisabled()
        .supportedFamilies([.systemLarge])
    }
}

struct LargeOverlayWidget: Widget {
    var body: some WidgetConfiguration {
        let kind = WidgetKind.largeOverlay
        return StaticConfiguration(kind: kind.rawValue, provider: RotationProvider()) { entry in
            RotationWidgetView(kind: kind, entry: entry)
        }
        .configurationDisplayName(kind.name)
        .contentMarginsDisabled()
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
