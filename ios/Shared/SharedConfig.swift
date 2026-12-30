import Foundation
import UIKit

enum SharedConfig {
    enum ConfigError: Error { case invalid }

    static func localURL() throws -> URL {
        try FileManager.default.url(for: .applicationSupportDirectory, in: .userDomainMask,
                                    appropriateFor: nil, create: true).appendingPathComponent("rotation.json")
    }

    static func encode(_ config: RotationConfig?) throws -> Data {
        if let config, !config.isValid { throw ConfigError.invalid }
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        encoder.outputFormatting = [.sortedKeys]
        return try encoder.encode(config)
    }

    static func decode(_ data: Data) throws -> RotationConfig? {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        let config = try decoder.decode(RotationConfig?.self, from: data)
        if let config, !config.isValid { throw ConfigError.invalid }
        return config
    }

    static func write(_ data: Data, to url: URL) throws {
        try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        try data.write(to: url, options: .atomic)
    }
}

enum MapArt {
    private static let cache = NSCache<NSString, UIImage>()

    static func image(for base: String) -> UIImage? {
        if let cached = cache.object(forKey: base as NSString) { return cached }
        guard let url = Bundle.main.url(forResource: base, withExtension: "webp"),
              let image = UIImage(contentsOfFile: url.path) else { return nil }
        cache.setObject(image, forKey: base as NSString)
        return image
    }
}
