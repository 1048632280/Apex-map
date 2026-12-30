import Foundation

enum MapEntry: String, Codable, CaseIterable, Identifiable {
    case brokenMoon = "broken-moon"
    case district = "e-district"
    case kingsCanyon = "kings-canyon"
    case olympus
    case stormPoint = "storm-point"
    case worldsEdge = "worlds-edge"

    var id: String { rawValue }
    var art: String { rawValue + "-official" }
    var thumb: String { rawValue + "-thumb" }

    var name: String {
        switch self {
        case .brokenMoon: return "残月"
        case .district: return "电力区"
        case .kingsCanyon: return "诸王峡谷"
        case .olympus: return "奥林匹斯"
        case .stormPoint: return "风暴点"
        case .worldsEdge: return "世界尽头"
        }
    }

    var english: String {
        switch self {
        case .brokenMoon: return "Broken Moon"
        case .district: return "E-District"
        case .kingsCanyon: return "Kings Canyon"
        case .olympus: return "Olympus"
        case .stormPoint: return "Storm Point"
        case .worldsEdge: return "World’s Edge"
        }
    }
}

struct RotationConfig: Codable, Equatable {
    let maps: [MapEntry]
    let secondsPerMap: Int
    let anchor: Date

    static let defaultDuration = 4 * 3600 + 30 * 60
    static let durations = stride(from: 300, through: 12 * 3600 + 55 * 60, by: 300)
    static let sample = RotationConfig(maps: [.district, .stormPoint, .olympus],
                                       secondsPerMap: defaultDuration, anchor: Date(timeIntervalSince1970: 0))

    var isValid: Bool {
        !maps.isEmpty && Set(maps).count == maps.count && Self.durations.contains(secondsPerMap)
            && (Date.distantPast...Date.distantFuture).contains(anchor)
    }
}

// MARK: - 槽位

struct RotationSlot: Identifiable, Equatable {
    let map: MapEntry
    let start: Date
    let end: Date

    var id: Date { start }
    var duration: TimeInterval { end.timeIntervalSince(start) }

    func remaining(at now: Date) -> TimeInterval {
        max(0, end.timeIntervalSince(now))
    }

    func progress(at now: Date) -> Double {
        guard duration > 0 else { return 0 }
        return min(1, max(0, now.timeIntervalSince(start) / duration))
    }
}

// MARK: - 纯计算

enum RotationEngine {
    /// 向下取整的整数除法，负数也要正确
    static func floorDiv(_ value: Int64, _ divisor: Int64) -> Int64 {
        precondition(divisor > 0)
        let quotient = value / divisor
        return value % divisor != 0 && value < 0 ? quotient - 1 : quotient
    }

    static func slotNumber(at now: Date, config: RotationConfig) -> Int64 {
        let step = Int64(max(1, config.secondsPerMap))
        let seconds = Int64(now.timeIntervalSince(config.anchor).rounded(.down))
        return floorDiv(seconds, step)
    }

    static func index(for slotNumber: Int64, mapCount: Int) -> Int {
        guard mapCount > 0 else { return 0 }
        let count = Int64(mapCount)
        return Int(((slotNumber % count) + count) % count)
    }

    static func upcoming(at now: Date, config: RotationConfig, count: Int) -> [RotationSlot] {
        guard !config.maps.isEmpty, count > 0, config.secondsPerMap > 0 else { return [] }

        let step = Int64(config.secondsPerMap)
        let number = slotNumber(at: now, config: config)
        let start = config.anchor.addingTimeInterval(Double(number * step))
        let startIndex = index(for: number, mapCount: config.maps.count)

        return (0..<count).map { offset in
            let slotStart = start.addingTimeInterval(Double(Int64(offset) * step))
            return RotationSlot(
                map: config.maps[(startIndex + offset) % config.maps.count],
                start: slotStart,
                end: slotStart.addingTimeInterval(Double(step))
            )
        }
    }

    static func slot(at now: Date, config: RotationConfig) -> RotationSlot? {
        upcoming(at: now, config: config, count: 1).first
    }

    // 包含当前地图，之后只取未来 24 小时内开始的场次。
    static func day(at now: Date, config: RotationConfig) -> [RotationSlot] {
        guard config.secondsPerMap > 0 else { return [] }
        let count = 2 + 86400 / config.secondsPerMap
        let end = now.addingTimeInterval(86400)
        return upcoming(at: now, config: config, count: count).filter { $0.start < end }
    }

    // 时间选择器只显示时分。午夜后的结束时间属于次日，保留最后一分钟的有效选择。
    static func nextSwitch(for time: Date, now: Date, calendar: Calendar = .current) -> Date? {
        let components = calendar.dateComponents([.hour, .minute], from: time)
        return calendar.nextDate(after: now, matching: components, matchingPolicy: .nextTime)
    }

    /// 从此刻和每次实际换图时间生成条目，短时长时限制数量以控制组件内存。
    static func widgetDates(at now: Date, config: RotationConfig) -> [Date] {
        guard let current = slot(at: now, config: config) else { return [] }
        let horizon = now.addingTimeInterval(12 * 3600)
        var dates = [now]
        var next = current.end
        repeat {
            dates.append(next)
            next = next.addingTimeInterval(current.duration)
        } while dates.count < 12 && next <= horizon
        return dates
    }

    /// 用户给出「当前是第 i 张，它将在 nextSwitchAt 结束」后反推锚点
    static func anchor(currentMapIndex: Int, nextSwitchAt: Date, secondsPerMap: Int) -> Date {
        let offset = Double((currentMapIndex + 1) * max(1, secondsPerMap))
        return nextSwitchAt.addingTimeInterval(-offset)
    }

    /// 结束时间是否落在当前槽位之内
    static func isPlausible(nextSwitchAt: Date, now: Date, secondsPerMap: Int) -> Bool {
        let step = Double(max(1, secondsPerMap))
        let start = nextSwitchAt.addingTimeInterval(-step)
        return now >= start.addingTimeInterval(-1) && now < nextSwitchAt
    }
}

// MARK: - 格式化

enum TimeFormat {
    static let clock: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "zh_CN")
        formatter.dateFormat = "HH:mm"
        return formatter
    }()

    static func day(_ date: Date, relativeTo now: Date, calendar: Calendar = .current) -> String {
        let delta = calendar.dateComponents([.day], from: calendar.startOfDay(for: now),
                                            to: calendar.startOfDay(for: date)).day
        switch delta {
        case 0: return "今天"
        case 1: return "明天"
        case 2: return "后天"
        default: return "\(calendar.component(.month, from: date))/\(calendar.component(.day, from: date))"
        }
    }

    static func range(_ start: Date, _ end: Date) -> String {
        let prefix = Calendar.current.isDate(start, inSameDayAs: end) ? "" : "次日 "
        return "\(clock.string(from: start)) – \(prefix)\(clock.string(from: end))"
    }

    static func countdown(_ interval: TimeInterval) -> String {
        let total = max(0, Int(interval.rounded(.up)))
        return String(format: "%02d:%02d:%02d", total / 3600, (total % 3600) / 60, total % 60)
    }

    /// 4 小时 30 分 / 45 分钟 / 1 小时
    static func duration(seconds: Int) -> String {
        let totalMinutes = max(0, seconds) / 60
        let hours = totalMinutes / 60
        let minutes = totalMinutes % 60
        if hours == 0 { return "\(minutes) 分钟" }
        if minutes == 0 { return "\(hours) 小时" }
        return "\(hours) 小时 \(minutes) 分"
    }
}
