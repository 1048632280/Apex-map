import SwiftUI
import WidgetKit

// MARK: - 小组件

struct SmallCurrentWidget: Widget {
    var body: some WidgetConfiguration {
        let kind = WidgetKind.smallCurrent
        return StaticConfiguration(kind: kind.rawValue, provider: RotationProvider(kind: kind)) { entry in
            RotationWidgetView(kind: kind, entry: entry)
        }
        .configurationDisplayName(kind.name)
        .description("地图大图、名称和剩余时间。")
        .supportedFamilies([.systemSmall])
    }
}

struct SmallCountdownWidget: Widget {
    var body: some WidgetConfiguration {
        let kind = WidgetKind.smallCountdown
        return StaticConfiguration(kind: kind.rawValue, provider: RotationProvider(kind: kind)) { entry in
            RotationWidgetView(kind: kind, entry: entry)
        }
        .configurationDisplayName(kind.name)
        .description("超大数字，一眼看到还剩多久。")
        .supportedFamilies([.systemSmall])
    }
}

struct SmallNextWidget: Widget {
    var body: some WidgetConfiguration {
        let kind = WidgetKind.smallNext
        return StaticConfiguration(kind: kind.rawValue, provider: RotationProvider(kind: kind)) { entry in
            RotationWidgetView(kind: kind, entry: entry)
        }
        .configurationDisplayName(kind.name)
        .description("下一张地图的大图和切换时间。")
        .supportedFamilies([.systemSmall])
    }
}

struct MediumSplitWidget: Widget {
    var body: some WidgetConfiguration {
        let kind = WidgetKind.mediumSplit
        return StaticConfiguration(kind: kind.rawValue, provider: RotationProvider(kind: kind)) { entry in
            RotationWidgetView(kind: kind, entry: entry)
        }
        .configurationDisplayName(kind.name)
        .description("左边当前地图大图，右边下一张。")
        .supportedFamilies([.systemMedium])
    }
}

struct MediumDualWidget: Widget {
    var body: some WidgetConfiguration {
        let kind = WidgetKind.mediumDual
        return StaticConfiguration(kind: kind.rawValue, provider: RotationProvider(kind: kind)) { entry in
            RotationWidgetView(kind: kind, entry: entry)
        }
        .configurationDisplayName(kind.name)
        .description("一整张地图大图，左右分栏。")
        .supportedFamilies([.systemMedium])
    }
}

struct LargeListWidget: Widget {
    var body: some WidgetConfiguration {
        let kind = WidgetKind.largeList
        return StaticConfiguration(kind: kind.rawValue, provider: RotationProvider(kind: kind)) { entry in
            RotationWidgetView(kind: kind, entry: entry)
        }
        .configurationDisplayName(kind.name)
        .description("上方当前地图大图，下方接下来三张。")
        .supportedFamilies([.systemLarge])
    }
}

struct LargeOverlayWidget: Widget {
    var body: some WidgetConfiguration {
        let kind = WidgetKind.largeOverlay
        return StaticConfiguration(kind: kind.rawValue, provider: RotationProvider(kind: kind)) { entry in
            RotationWidgetView(kind: kind, entry: entry)
        }
        .configurationDisplayName(kind.name)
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
