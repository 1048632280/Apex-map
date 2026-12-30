import WidgetKit

enum WidgetKind: String, CaseIterable {
    case smallCurrent = "small_current"
    case smallCountdown = "small_countdown"
    case mediumSplit = "medium_split"
    case mediumDual = "medium_dual"
    case largeList = "large_list"
    case largeOverlay = "large_overlay"

    var family: WidgetFamily {
        switch self {
        case .smallCurrent, .smallCountdown: return .systemSmall
        case .mediumSplit, .mediumDual: return .systemMedium
        case .largeList, .largeOverlay: return .systemLarge
        }
    }

    var name: String {
        switch self {
        case .smallCurrent: return "当前地图"
        case .smallCountdown: return "极简倒计时"
        case .mediumSplit: return "当前与下一张"
        case .mediumDual: return "双图对照"
        case .largeList: return "轮换时间线"
        case .largeOverlay: return "全景排程"
        }
    }
}
