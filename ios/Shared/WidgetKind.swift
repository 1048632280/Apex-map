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
