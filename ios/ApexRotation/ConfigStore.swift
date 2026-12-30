import Foundation
import Combine
import WidgetKit

final class ConfigStore: ObservableObject {
    @Published private(set) var config: RotationConfig?
    @Published var error: String?

    init() {
        config = try? SharedConfig.decode(Data(contentsOf: SharedConfig.localURL()))
        syncWidgets()
    }

    @discardableResult
    func save(_ value: RotationConfig?) -> Bool {
        do {
            try SharedConfig.write(SharedConfig.encode(value), to: SharedConfig.localURL())
            config = value
            syncWidgets()
            return true
        } catch {
            self.error = "无法保存配置"
            return false
        }
    }

    private func syncWidgets() {
        guard let storage = AppGroups.resolve() else { return }
        do {
            if try storage.publish(config) {
                WidgetCenter.shared.reloadAllTimelines()
            }
        } catch {
            self.error = "小组件更新失败"
        }
    }
}
