import Foundation
import Combine
import SwiftUI
import WidgetKit

enum WidgetSyncStatus: Equatable {
    case missingExtension
    case noGroup
    case writeFailed
    case uncalibrated
    case waiting
    case submitted([WidgetKind])

    var title: String {
        switch self {
        case .missingExtension: return "未安装小组件扩展"
        case .noGroup: return "没有可用的共享组"
        case .writeFailed: return "共享配置写入失败"
        case .uncalibrated: return "等待校准"
        case .waiting: return "等待小组件生成排程"
        case .submitted: return "已向系统提交排程"
        }
    }

    var detail: String {
        switch self {
        case .missingExtension: return "请在重签时保留小组件扩展。"
        case .noGroup: return "请检查签名是否给主 App 和小组件授权了相同的 App Group。"
        case .writeFailed: return "请检查地图配置、可用空间和共享目录权限后重试。"
        case .uncalibrated: return "设置好轮换顺序和结束时间后，点「应用校准」。"
        case .waiting: return "请先添加桌面小组件。系统可能延迟刷新，稍后可重新同步。"
        case .submitted(let kinds):
            let styles = kinds.map(\.name).joined(separator: "、")
            return "\(styles) 已提交当前排程。若桌面持续显示灰条，可试用下方的无图模式。"
        }
    }
}

final class ConfigStore: ObservableObject {
    private static let themeKey = "themeMode"
    private static let durationMigratedKey = "durationMigratedTo270"
    private static let textOnlyKey = "widgetTextOnly"

    @Published private(set) var config: RotationConfig
    @Published private(set) var themeMode: ThemeMode
    @Published private(set) var widgetStatus: WidgetSyncStatus = .noGroup
    @Published private(set) var widgetGroup: String?
    @Published private(set) var widgetTextOnly = UserDefaults.standard.bool(forKey: ConfigStore.textOnlyKey)
    @Published private(set) var lastRevision: UUID?
    @Published private(set) var localSaveFailed = false
    private var pendingMapEdit = false

    init() {
        var loaded = SharedConfig.load()
        // 旧版本默认是 60 分钟；只迁移一次，避免覆盖用户后来手动选的 1 小时
        if !UserDefaults.standard.bool(forKey: Self.durationMigratedKey) {
            UserDefaults.standard.set(true, forKey: Self.durationMigratedKey)
            if loaded.secondsPerMap == 3600 {
                loaded.secondsPerMap = RotationConfig.defaultSecondsPerMap
                SharedConfig.save(loaded)
            }
        }
        self.config = loaded

        let raw = UserDefaults.standard.string(forKey: Self.themeKey) ?? ThemeMode.system.rawValue
        self.themeMode = ThemeMode(rawValue: raw) ?? .system
        // 从无小组件版本升级或重新签名后，首次打开就同步本地排程。
        syncWidgets()
    }

    var isCalibrated: Bool {
        config.calibrated && !config.maps.isEmpty
    }

    // MARK: - 查询

    func currentSlot(at now: Date) -> RotationSlot? {
        RotationEngine.slot(at: now, config: config)
    }

    func upcoming(at now: Date, count: Int) -> [RotationSlot] {
        RotationEngine.upcoming(at: now, config: config, count: count)
    }

    // MARK: - 修改

    func calibrate(currentMapIndex: Int, nextSwitchAt: Date) {
        config.anchor = RotationEngine.anchor(
            currentMapIndex: currentMapIndex,
            nextSwitchAt: nextSwitchAt,
            secondsPerMap: config.secondsPerMap
        )
        config.calibrated = true
        config.calibratedAt = .now
        persist()
    }

    func calibrateJustSwitched(currentMapIndex: Int, now: Date) {
        calibrate(
            currentMapIndex: currentMapIndex,
            nextSwitchAt: now.addingTimeInterval(Double(config.secondsPerMap))
        )
    }

    func setSecondsPerMap(_ seconds: Int) {
        let duration = max(60, seconds)
        guard duration != config.secondsPerMap else { return }
        config.secondsPerMap = duration
        persist(deferWidgetUpdate: !isCalibrated)
    }

    func moveMaps(from source: IndexSet, to destination: Int) {
        config.maps.move(fromOffsets: source, toOffset: destination)
        invalidateCalibration()
    }

    func toggleMap(_ map: MapEntry) {
        if let index = config.maps.firstIndex(where: { $0.slug == map.slug }) {
            guard config.maps.count > 1 else { return }
            config.maps.remove(at: index)
        } else {
            config.maps.append(map)
        }
        invalidateCalibration()
    }

    func moveMap(from source: Int, to destination: Int) {
        guard config.maps.indices.contains(source),
              config.maps.indices.contains(destination),
              source != destination else { return }
        let map = config.maps.remove(at: source)
        config.maps.insert(map, at: destination)
        invalidateCalibration()
    }

    private func invalidateCalibration() {
        config.calibrated = false
        config.calibratedAt = nil
        // 在校准页内拖动或增删地图时只保存到本地，避免系统先缓存一串未校准时间线。
        persist(deferWidgetUpdate: true)
    }

    func finishMapEdits() {
        if pendingMapEdit { syncWidgets() }
    }

    func reset() {
        config = .fallback
        persist()
    }

    // MARK: - 主题

    func toggleTheme() {
        setTheme(themeMode.toggled)
    }

    func setTheme(_ mode: ThemeMode) {
        themeMode = mode
        UserDefaults.standard.set(mode.rawValue, forKey: Self.themeKey)
    }

    // MARK: - 备份

    func exportText() -> String {
        SharedConfig.exportText(config)
    }

    @discardableResult
    func importText(_ text: String) -> Bool {
        guard let imported = SharedConfig.importText(text) else { return false }
        config = imported
        persist()
        return true
    }

    // MARK: - 持久化

    private func persist(deferWidgetUpdate: Bool = false) {
        config.updatedAt = .now
        localSaveFailed = !SharedConfig.save(config)
        if deferWidgetUpdate {
            pendingMapEdit = true
            widgetStatus = .uncalibrated
            return
        }
        syncWidgets()
    }

    func setWidgetTextOnly(_ value: Bool) {
        widgetTextOnly = value
        UserDefaults.standard.set(value, forKey: Self.textOnlyKey)
        if isCalibrated { syncWidgets(force: true) }
    }

    func syncWidgets(force: Bool = false) {
        pendingMapEdit = false
        guard AppGroups.hasWidget else {
            widgetGroup = nil
            widgetStatus = .missingExtension
            return
        }
        guard let storage = AppGroups.resolve() else {
            widgetGroup = nil
            widgetStatus = .noGroup
            return
        }
        widgetGroup = storage.group
        do {
            let revision = try storage.publish(config, textOnly: widgetTextOnly, force: force)
            let submitted = storage.submittedKinds(for: revision)
            widgetStatus = isCalibrated ? (submitted.isEmpty ? .waiting : .submitted(submitted)) : .uncalibrated
            if revision != lastRevision && submitted.isEmpty {
                WidgetCenter.shared.reloadAllTimelines()
            }
            lastRevision = revision
        } catch {
            widgetStatus = .writeFailed
        }
    }

    func checkWidgetReceipt() {
        switch widgetStatus {
        case .waiting, .submitted: break
        default: return
        }
        guard let revision = lastRevision, let storage = AppGroups.resolve() else { return }
        let kinds = storage.submittedKinds(for: revision)
        let status: WidgetSyncStatus = kinds.isEmpty ? .waiting : .submitted(kinds)
        if status != widgetStatus { widgetStatus = status }
    }
}
