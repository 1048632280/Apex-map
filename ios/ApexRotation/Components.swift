import SwiftUI

struct CircleButtonStyle: ButtonStyle {
    var onMap = false
    @Environment(\.colorScheme) private var scheme

    func makeBody(configuration: Configuration) -> some View {
        let palette = Palette.forScheme(scheme)
        configuration.label
            .font(.system(size: 15, weight: .semibold))
            .foregroundStyle(onMap ? Color.white : palette.ink)
            .frame(width: 36, height: 36)
            .background(onMap ? .black.opacity(0.34) : palette.fill, in: Circle())
            .overlay(Circle().stroke(.white.opacity(onMap ? 0.22 : 0), lineWidth: 0.7))
            .frame(width: 44, height: 44)
            .contentShape(Rectangle())
            .opacity(configuration.isPressed ? 0.6 : 1)
    }
}

struct ThemeButton: View {
    let toggle: () -> Void
    @Environment(\.colorScheme) private var scheme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        let dark = scheme == .dark
        Button {
            withAnimation(reduceMotion ? nil : .easeInOut(duration: 0.35)) { toggle() }
        } label: {
            ZStack {
                Image(systemName: "sun.max").opacity(dark ? 1 : 0)
                Image(systemName: "moon")
                    .rotationEffect(.degrees(reduceMotion ? 0 : -180))
                    .opacity(dark ? 0 : 1)
            }
            .rotationEffect(.degrees(dark || reduceMotion ? 0 : 180))
            .animation(reduceMotion ? nil : .easeInOut(duration: 0.3), value: dark)
        }
        .accessibilityLabel(dark ? "切换到浅色" : "切换到深色")
    }
}

struct PrimaryButtonStyle: ButtonStyle {
    @Environment(\.colorScheme) private var scheme
    @Environment(\.isEnabled) private var enabled

    func makeBody(configuration: Configuration) -> some View {
        let palette = Palette.forScheme(scheme)
        configuration.label.font(.headline)
            .foregroundStyle(palette.onAccent)
            .padding(.vertical, 15)
            .frame(maxWidth: .infinity)
            .background(palette.accent, in: RoundedRectangle(cornerRadius: 15, style: .continuous))
            .opacity(!enabled ? 0.42 : configuration.isPressed ? 0.75 : 1)
    }
}

struct SheetTitle: View {
    let text: String
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        Text(text)
            .font(.headline)
            .lineLimit(1)
            .minimumScaleFactor(0.7)
            .accessibilityAddTraits(.isHeader)
            .padding(.horizontal, 48)
            .frame(maxWidth: .infinity, minHeight: 60)
            .overlay(alignment: .trailing) {
                Button { dismiss() } label: { Image(systemName: "xmark") }
                    .buttonStyle(CircleButtonStyle())
                    .accessibilityLabel("关闭")
            }
            .padding(.top, 8)
    }
}

struct TimelineRow: View {
    let slot: RotationSlot
    let now: Date
    let first: Bool
    let last: Bool
    var compact = false
    @Environment(\.colorScheme) private var scheme
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        let palette = Palette.forScheme(scheme)
        let primary = first ? palette.accent : palette.ink
        let day = TimeFormat.day(slot.start, relativeTo: now)
        HStack(spacing: compact ? 10 : 14) {
            VStack(alignment: .leading, spacing: 4) {
                Text(TimeFormat.clock.string(from: slot.start))
                    .font(.title3.weight(.semibold)).monospacedDigit().foregroundStyle(primary)
                Text(first && day == "今天" ? "下一张" : day)
                    .font(.caption).foregroundStyle(palette.secondary)
            }
            .frame(width: typeSize.isAccessibilitySize ? 98 : 66, alignment: .leading)
            .lineLimit(1).minimumScaleFactor(0.65)

            GeometryReader { proxy in
                Rectangle().fill(palette.rule)
                    .frame(width: 1, height: proxy.size.height * (first || last ? 0.5 : 1))
                    .offset(x: 5, y: first ? proxy.size.height / 2 : 0)
                Circle().fill(first ? palette.accent : palette.page)
                    .overlay(Circle().stroke(first ? palette.accent : palette.secondary, lineWidth: 1.5))
                    .frame(width: 9, height: 9)
                    .background(Circle().fill(palette.accent.opacity(first ? 0.16 : 0)).padding(-5))
                    .position(x: 5.5, y: proxy.size.height / 2)
            }
            .frame(width: 11)
            .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: 3) {
                Text(slot.map.name).font(.body.weight(.semibold)).foregroundStyle(primary)
                Text(slot.map.english).font(.caption).foregroundStyle(palette.secondary)
            }
            .lineLimit(1).minimumScaleFactor(0.72)
            Spacer(minLength: 0)
            if !typeSize.isAccessibilitySize {
                MapImage(resource: slot.map.thumb)
                    .frame(width: compact ? 62 : 77, height: compact ? 40 : 49)
                    .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
            }
        }
        .frame(height: typeSize.isAccessibilitySize ? 112 : compact ? 59 : 68)
        .accessibilityElement(children: .combine)
    }
}
