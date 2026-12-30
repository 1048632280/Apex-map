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
                .foregroundStyle(palette.secondary)
                .padding(14)
        } else {
            switch kind {
            case .smallCurrent, .smallCountdown:
                SmallMapWidgetView(current: entry.current, minimal: kind == .smallCountdown)
            case .mediumSplit, .mediumDual:
                MediumMapWidgetView(current: entry.current, next: entry.upcoming[0], paired: kind == .mediumDual)
            case .largeList, .largeOverlay:
                WidgetSchedule(entry: entry, panoramic: kind == .largeOverlay)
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
        .font(.system(size: size, weight: .semibold, design: .rounded))
        .monospacedDigit()
        .lineLimit(1)
        .minimumScaleFactor(0.64)
        .accessibilityLabel("剩余时间")
    }
}

struct WidgetProgress: View {
    let slot: RotationSlot
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        let palette = Palette.forScheme(scheme)
        VStack(spacing: 5) {
            if #available(iOS 16.0, *) {
                ProgressView(timerInterval: slot.start...slot.end, countsDown: false) {
                    EmptyView()
                } currentValueLabel: {
                    EmptyView()
                }
                .progressViewStyle(.linear)
                .tint(palette.accent)
                .accessibilityHidden(true)
            }
            HStack {
                Text(TimeFormat.clock.string(from: slot.start))
                Spacer()
                Text(TimeFormat.clock.string(from: slot.end))
            }
            .font(.system(size: 11, weight: .medium))
            .monospacedDigit()
            .foregroundStyle(palette.secondary)
        }
    }
}

struct MapThumbnail: View {
    let map: MapEntry
    var radius: CGFloat = 10

    var body: some View {
        MapImage(resource: map.thumb)
            .clipShape(RoundedRectangle(cornerRadius: radius, style: .continuous))
    }
}

struct MapBadge: View {
    let title: String
    var active = false

    var body: some View {
        HStack(spacing: 4) {
            if active { Circle().fill(Palette.dark.accent).frame(width: 6, height: 6) }
            Text(title).font(.system(size: 11, weight: .semibold))
        }
        .foregroundStyle(.white)
        .padding(.horizontal, 8)
        .padding(.vertical, 4)
        .background(.black.opacity(0.6), in: Capsule())
    }
}
