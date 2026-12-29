import Foundation
import UIKit

// MARK: - 主 App 的本地配置与备份

enum SharedConfig {
    static let fileName = "rotation.json"

    static func fileURL() -> URL? {
        FileManager.default
            .urls(for: .applicationSupportDirectory, in: .userDomainMask)
            .first?
            .appendingPathComponent(fileName)
    }

    private static func decoder() -> JSONDecoder {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return decoder
    }

    private static func encoder() -> JSONEncoder {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        return encoder
    }

    static func load(from url: URL) -> RotationConfig? {
        guard
            let data = try? Data(contentsOf: url),
            let config = try? decoder().decode(RotationConfig.self, from: data),
            !config.maps.isEmpty, (60...86400).contains(config.secondsPerMap)
        else {
            return nil
        }
        return config
    }

    static func load() -> RotationConfig {
        if let url = fileURL(), let local = load(from: url) { return local }
        // 仅迁移 0.1.0 原生签名的旧路径，避免误读其他 App 的同名文件。
        if let storage = AppGroups.resolve(), storage.group == AppGroups.original,
           let legacy = load(from: storage.root.appendingPathComponent(fileName)) {
            save(legacy)
            return legacy
        }
        return .fallback
    }

    @discardableResult
    static func save(_ config: RotationConfig) -> Bool {
        guard let url = fileURL() else { return false }
        do {
            try FileManager.default.createDirectory(
                at: url.deletingLastPathComponent(),
                withIntermediateDirectories: true
            )
            try encoder().encode(config).write(to: url, options: .atomic)
            return true
        } catch {
            return false
        }
    }

    static func exportText(_ config: RotationConfig) -> String {
        guard let data = try? encoder().encode(config) else { return "{}" }
        return String(decoding: data, as: UTF8.self)
    }

    static func importText(_ text: String) -> RotationConfig? {
        guard let data = text.data(using: .utf8) else { return nil }
        guard
            let config = try? decoder().decode(RotationConfig.self, from: data),
            !config.maps.isEmpty, (60...86400).contains(config.secondsPerMap)
        else {
            return nil
        }
        return config
    }
}

// MARK: - 地图图片（资源平铺在 bundle 里）

enum MapArt {
    private static let cache = NSCache<NSString, UIImage>()

    static func image(for base: String) -> UIImage? {
        guard !base.isEmpty else { return nil }
        if let cached = cache.object(forKey: base as NSString) {
            return cached
        }
        for directory in [nil, "image"] as [String?] {
            guard
                let url = Bundle.main.url(forResource: base, withExtension: "webp", subdirectory: directory),
                let image = UIImage(contentsOfFile: url.path)
            else {
                continue
            }
            cache.setObject(image, forKey: base as NSString)
            return image
        }
        return nil
    }
}
