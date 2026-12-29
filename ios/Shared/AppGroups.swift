import Foundation

/// 两个进程都检查同一对包，避免重签后各自选择不同的第一个组。
enum AppGroups {
    static let original = "group.com.apexmap.rotation"
    private static let key = "com.apple.security.application-groups"

    private static let bundles: (app: URL, widget: URL) = {
        let main = Bundle.main.bundleURL
        if main.pathExtension == "appex" {
            return (main.deletingLastPathComponent().deletingLastPathComponent(), main)
        }
        return (main, main.appendingPathComponent("PlugIns/ApexRotationWidgets.appex"))
    }()

    static var hasWidget: Bool {
        FileManager.default.fileExists(atPath: bundles.widget.path)
    }

    // 安装期间签名不会变化。仅缓存候选列表，临时访问失败时允许重新获取容器。
    private static let candidates = ordered(app: groups(in: bundles.app), widget: groups(in: bundles.widget))

    static func resolve() -> WidgetStorage? {
        select(candidates) {
            FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: $0)
        }
    }

    static func select(_ ids: [String], container: (String) -> URL?) -> WidgetStorage? {
        for id in ids {
            if let root = container(id) {
                return WidgetStorage(group: id, root: root)
            }
        }
        return nil
    }

    static func ordered(app: [String]?, widget: [String]?) -> [String] {
        // nil 表示无法读取元数据；空列表表示签名明确没有授权。
        let known = [app, widget].compactMap { $0 }
        guard let first = known.first else { return [original] }
        let common = known.dropFirst().reduce(Set(first)) { $0.intersection($1) }
        let others = common.filter {
            $0 != original && $0.hasPrefix("group.") && $0.count > 6 &&
            $0.range(of: #"[^A-Za-z0-9.-]"#, options: .regularExpression) == nil
        }.sorted()
        return (common.contains(original) ? [original] : []) + others
    }

    private static func groups(in url: URL) -> [String]? {
        // 描述文件允许的组可能多于实际签入的组，优先读取可执行文件中的权限清单。
        if let executable = Bundle(url: url)?.executableURL,
           let data = try? Data(contentsOf: executable, options: .mappedIfSafe),
           let groups = signedGroups(in: data) {
            return groups
        }
        guard let profile = try? Data(contentsOf: url.appendingPathComponent("embedded.mobileprovision"))
        else { return nil }
        return profileGroups(in: profile)
    }

    static func profileGroups(in data: Data) -> [String]? {
        guard let start = data.range(of: Data("<?xml".utf8)),
              let end = data.range(of: Data("</plist>".utf8), in: start.upperBound..<data.endIndex),
              let plist = dictionary(data[start.lowerBound..<end.upperBound]),
              let entitlements = plist["Entitlements"] as? [String: Any] else { return nil }
        return entitlements[key] as? [String] ?? []
    }

    private static func dictionary(_ data: Data) -> [String: Any]? {
        try? PropertyListSerialization.propertyList(from: data, format: nil) as? [String: Any]
    }

    /// 只读取 iPhone 单架构 Mach-O 的 XML 权限清单，其他格式由描述文件提供候选值。
    /// 元数据不授予权限，容器的实际访问权由系统检查。
    static func signedGroups(in data: Data) -> [String]? {
        func word(_ offset: Int, littleEndian: Bool = false) -> Int {
            let bytes = data[(data.startIndex + offset)..<(data.startIndex + offset + 4)]
            return littleEndian
                ? bytes.reversed().reduce(0) { ($0 << 8) | Int($1) }
                : bytes.reduce(0) { ($0 << 8) | Int($1) }
        }

        guard data.count >= 32, word(0) == 0xcffaedfe else { return nil }
        let commandsEnd = 32 + word(20, littleEndian: true)
        guard commandsEnd <= data.count else { return nil }
        var command = 32
        for _ in 0..<word(16, littleEndian: true) {
            guard command + 8 <= commandsEnd else { return nil }
            let length = word(command + 4, littleEndian: true)
            guard length >= 8, command + length <= commandsEnd else { return nil }
            defer { command += length }
            guard word(command, littleEndian: true) == 0x1d else { continue } // LC_CODE_SIGNATURE
            guard length >= 16 else { return nil }
            let start = word(command + 8, littleEndian: true)
            let limit = start + word(command + 12, littleEndian: true)
            guard start + 12 <= limit, limit <= data.count, word(start) == 0xfade0cc0 else { return nil }
            let end = start + word(start + 4)
            let count = word(start + 8)
            guard start + 12 + count * 8 <= end, end <= limit else { return nil }
            for index in 0..<count {
                let item = start + 12 + index * 8
                guard word(item) == 5 else { continue } // CSSLOT_ENTITLEMENTS
                let blob = start + word(item + 4)
                guard blob + 8 <= end, word(blob) == 0xfade7171 else { return nil }
                let stop = blob + word(blob + 4)
                guard blob + 8 < stop, stop <= end,
                      let plist = dictionary(data.subdata(in: (data.startIndex + blob + 8)..<(data.startIndex + stop)))
                else { return nil }
                return plist[key] as? [String] ?? []
            }
            return nil
        }
        return nil
    }
}
