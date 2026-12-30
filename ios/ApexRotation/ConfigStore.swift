import Foundation
import Combine
import WidgetKit

final class ConfigStore: ObservableObject {
    @Published private(set) var config: RotationConfig?
    @Published var error: String?
    @Published var widgetTheme: ThemeMode {
        didSet {
            UserDefaults.standard.set(widgetTheme.rawValue, forKey: "widgetTheme")
            syncWidgets()
        }
    }

    init() {
        widgetTheme = UserDefaults.standard.string(forKey: "widgetTheme").flatMap(ThemeMode.init(rawValue:)) ?? .system
        config = try? SharedConfig.decode(Data(contentsOf: SharedConfig.localURL()))
        syncWidgets()
    }

    func save(_ value: RotationConfig) -> Bool {
        do {
            try SharedConfig.write(SharedConfig.encode(value), to: SharedConfig.localURL())
            config = value
            syncWidgets()
            return error == nil
        } catch {
            self.error = "无法保存配置"
            return false
        }
    }

    private func syncWidgets() {
        guard let storage = AppGroups.resolve() else { return }
        do {
            let changed = try config.map { try storage.publish($0) } ?? false
            let themeChanged = try storage.publishTheme(widgetTheme)
            if changed || themeChanged {
                WidgetCenter.shared.reloadAllTimelines()
            }
        } catch {
            self.error = "小组件更新失败"
        }
    }
}
