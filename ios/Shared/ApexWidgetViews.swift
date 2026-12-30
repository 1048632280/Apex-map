import SwiftUI
import WidgetKit

struct RotationWidgetView: View {
    let kind: WidgetKind
    let entry: RotationEntry
    @Environment(\.colorScheme) private var scheme

    private var palette: Palette { .forScheme(scheme) }

    var body: some View {
        content
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .foregroundStyle(palette.ink)
            .lineLimit(1)
            .minimumScaleFactor(0.7)
            .overlay(alignment: .topTrailing) {
                if entry.isSample {
                    Text("示例")
                        .font(.system(size: 10, weight: .medium))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 6).padding(.vertical, 3)
                        .background(.black.opacity(0.65), in: Capsule())
                        .padding(8)
                }
            }
            .modifier(WidgetSurface(color: palette.panel))
    }

    @ViewBuilder
    private var content: some View {
        if let issue = entry.issue {
            Label(issue.rawValue, systemImage: "exclamationmark.circle")
                .font(.caption.weight(.medium))
                .lineLimit(2)
                .foregroundStyle(palette.secondary)
                .padding(14)
        } else {
            switch kind {
            case .smallCurrent, .smallCountdown:
                SmallMapWidgetView(current: entry.current, minimal: kind == .smallCountdown)
            case .mediumSplit, .mediumDual:
                MediumMapWidgetView(current: entry.current, next: entry.upcoming[0], paired: kind == .mediumDual)
            case .largeList, .largeOverlay:
                WidgetSchedule(entry: entry, immersive: kind == .largeOverlay)
            }
        }
    }
}

// 只把底色交给系统，地图与文字始终处于同一内容层。
private struct WidgetSurface: ViewModifier {
    let color: Color

    func body(content: Content) -> some View {
        if #available(iOS 17.0, *), Bundle.main.bundleURL.pathExtension == "appex" {
            content.containerBackground(for: .widget) { color }
        } else {
            content.background(color)
        }
    }
}

struct WidgetTimer: View {
    let slot: RotationSlot
    let size: CGFloat

    var body: some View {
        Group {
            if #available(iOS 16.0, *) {
                Text(timerInterval: slot.start...slot.end, countsDown: true)
            } else {
                Text(slot.end, style: .timer)
            }
        }
        .font(.system(size: size, weight: .semibold))
        .monospacedDigit()
        .lineLimit(1)
        .minimumScaleFactor(0.64)
        .accessibilityLabel("剩余时间")
    }
}

struct WidgetMapTitle: View {
    let label: String
    let map: MapEntry
    let size: CGFloat
    var alignment: HorizontalAlignment = .leading

    var body: some View {
        VStack(alignment: alignment, spacing: 3) {
            Text(label).font(.system(size: 11, weight: .semibold)).kerning(0.6).opacity(0.84)
            Text(map.name).font(.system(size: size, weight: .bold))
        }
    }
}

struct WidgetArtwork: View {
    let map: MapEntry
    var next: MapEntry?
    var immersive = false
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        let color = scheme == .dark ? Color.black : Palette.light.page
        ZStack {
            if let next, next != map {
                // 两张图都保留中央主体，仅在卡片中间交叠的区域渐变。
                GeometryReader { proxy in
                    let width = proxy.size.width
                    MapImage(resource: map.thumb)
                        .frame(width: width * 0.6)
                    MapImage(resource: next.thumb)
                        .frame(width: width * 0.6)
                        .mask(LinearGradient(colors: [.clear, .black], startPoint: .leading,
                                             endPoint: UnitPoint(x: 1.0 / 3.0, y: 0.5)))
                        .offset(x: width * 0.4)
                }
            } else {
                MapImage(resource: map.thumb)
            }

            LinearGradient(stops: [
                .init(color: color.opacity(immersive ? 0.85 : 0.03), location: 0),
                .init(color: color.opacity(immersive ? 0.55 : 0.09), location: 0.19),
                .init(color: color.opacity(immersive ? 0.16 : 0.25), location: 0.32),
                .init(color: color.opacity(scheme == .dark ? 0.60 : 0.76), location: 0.57),
                .init(color: color.opacity(0.94), location: 1)
            ], startPoint: .top, endPoint: .bottom)
        }
        .clipped()
        .accessibilityHidden(true)
    }
}
