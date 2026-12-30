import Foundation

enum WidgetIssue: String, Error {
    case noGroup = "共享组不可用"
    case unreadable = "配置读取失败"
    case uncalibrated = "打开 Apex Map 校准"
}

struct WidgetStorage {
    let root: URL

    private var url: URL {
        root.appendingPathComponent("com.apexmap.rotation/rotation.json")
    }

    // 本地配置为唯一数据源。小组件只读共享副本，数据未变化时无需重建时间线。
    func publish(_ config: RotationConfig) throws -> Bool {
        let data = try SharedConfig.encode(config)
        if (try? Data(contentsOf: url)) == data { return false }
        try SharedConfig.write(data, to: url)
        return true
    }

    private var themeURL: URL {
        url.deletingLastPathComponent().appendingPathComponent("theme")
    }

    var theme: ThemeMode {
        guard let value = try? String(contentsOf: themeURL, encoding: .utf8),
              let theme = ThemeMode(rawValue: value) else { return .system }
        return theme
    }

    func publishTheme(_ value: ThemeMode) throws -> Bool {
        if theme == value { return false }
        try SharedConfig.write(Data(value.rawValue.utf8), to: themeURL)
        return true
    }

    func read() -> Result<RotationConfig, WidgetIssue> {
        do {
            return .success(try SharedConfig.decode(Data(contentsOf: url)))
        } catch CocoaError.fileReadNoSuchFile {
            return .failure(.uncalibrated)
        } catch {
            return .failure(.unreadable)
        }
    }
}
