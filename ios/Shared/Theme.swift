import SwiftUI

enum ThemeMode: String {
    case system, light, dark

    var colorScheme: ColorScheme? {
        switch self {
        case .system: return nil
        case .light: return .light
        case .dark: return .dark
        }
    }
}

struct Palette {
    let page: Color
    let panel: Color
    let ink: Color
    let secondary: Color
    let accent: Color
    let onAccent: Color
    let track: Color

    var rule: Color { secondary.opacity(0.24) }
    var fill: Color { secondary.opacity(0.13) }

    static let light = Palette(
        page: Color(hex: 0xf7fafb), panel: .white,
        ink: Color(hex: 0x112337), secondary: Color(hex: 0x4c6074),
        accent: Color(hex: 0x006f73), onAccent: .white, track: Color(hex: 0xabc1cc)
    )
    static let dark = Palette(
        page: Color(hex: 0x0b0f1b), panel: Color(hex: 0x161d2c),
        ink: Color(hex: 0xf7f9ff), secondary: Color(hex: 0xadb6ca),
        accent: Color(hex: 0x73ecda), onAccent: Color(hex: 0x062c27), track: Color(hex: 0x3a465e)
    )

    static func forScheme(_ scheme: ColorScheme) -> Palette {
        scheme == .dark ? .dark : .light
    }
}

private extension Color {
    init(hex: UInt32) {
        self.init(.sRGB, red: Double(hex >> 16) / 255,
                  green: Double((hex >> 8) & 255) / 255, blue: Double(hex & 255) / 255)
    }
}

struct MapImage: View {
    let resource: String

    var body: some View {
        Color.clear.overlay {
            if let image = MapArt.image(for: resource) {
                Image(uiImage: image).resizable().scaledToFill()
            }
        }
        .clipped()
        .accessibilityHidden(true)
    }
}
