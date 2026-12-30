import SwiftUI
import WidgetKit

struct RotationWidgetView: View {
    let kind: WidgetKind
    let entry: RotationEntry
    @Environment(\.colorScheme) private var scheme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var palette: Palette { .forScheme(scheme) }
    private var current: RotationSlot { entry.current }
    private var next: RotationSlot { entry.upcoming[0] }

    var body: some View {
        Group {
            if let issue = entry.issue {
                Label(issue.rawValue, systemImage: "exclamationmark.circle")
                    .font(.caption.weight(.medium))
                    .foregroundStyle(palette.secondary)
                    .padding(14)
            } else {
                content
                    .id(current.start)
                    .transition(.opacity)
                    .animation(reduceMotion ? nil : .easeInOut(duration: 0.35), value: current.start)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .modifier(WidgetBackground {
            if entry.issue == nil { artwork } else { palette.panel }
        })
        .overlay(alignment: .topTrailing) {
            if entry.isSample {
                Text("示例")
                    .font(.system(size: 10, weight: .medium))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 6).padding(.vertical, 3)
                    .background(.black.opacity(0.65), in: Capsule())
                    .padding(6)
            }
        }
    }

    @ViewBuilder
    private var artwork: some View {
        switch kind {
        case .smallCountdown:
            palette.panel.overlay {
                MapImage(resource: current.map.thumb)
                    .mask(LinearGradient(colors: [.clear, .black.opacity(0.12), .black],
                                         startPoint: .center, endPoint: .bottom))
            }
        case .mediumDual:
            GeometryReader { proxy in
                let width = proxy.size.width
                ZStack {
                    MapImage(resource: current.map.thumb)
                        .frame(width: width * 0.64)
                        .frame(width: width, alignment: .leading)
                    MapImage(resource: next.map.thumb)
                        .frame(width: width * 0.64)
                        .mask(LinearGradient(colors: [.clear, .black], startPoint: .leading,
                                             endPoint: UnitPoint(x: 0.42, y: 0.5)))
                        .frame(width: width, alignment: .trailing)
                    shade
                }
            }
        case .largeList:
            palette.panel
        case .largeOverlay:
            MapImage(resource: current.map.thumb)
                .overlay(LinearGradient(colors: [.black.opacity(0.65), .black.opacity(0.18),
                                                 .black.opacity(0.73), .black.opacity(0.92)],
                                        startPoint: .top, endPoint: .bottom))
        case .smallCurrent, .mediumSplit:
            MapImage(resource: current.map.thumb).overlay(shade)
        }
    }

    private var shade: some View {
        LinearGradient(colors: [.black.opacity(0.04), .black.opacity(0.38), .black.opacity(0.91)],
                       startPoint: .top, endPoint: .bottom)
    }

    @ViewBuilder
    private var content: some View {
        switch kind {
        case .smallCurrent:
            currentInfo
        case .smallCountdown:
            VStack(alignment: .leading, spacing: 6) {
                Text(current.map.name).font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(palette.accent)
                WidgetTimer(slot: current, size: 31)
                WidgetScale(slot: current, color: palette.accent)
                Spacer(minLength: 0)
            }
            .foregroundStyle(palette.ink)
            .padding(15)
        case .mediumSplit:
            HStack(spacing: 0) {
                currentInfo
                VStack(alignment: .leading, spacing: 4) {
                    caption("下一张", color: palette.secondary)
                    Text(next.map.name).font(.system(size: 18, weight: .bold))
                    Spacer(minLength: 5)
                    Text(TimeFormat.clock.string(from: next.start))
                        .font(.system(size: 26, weight: .semibold)).monospacedDigit()
                        .foregroundStyle(palette.accent)
                    Text("\(TimeFormat.clock.string(from: next.end)) 结束")
                        .font(.system(size: 12)).foregroundStyle(palette.secondary)
                }
                .padding(16)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
                .background(palette.panel)
                .foregroundStyle(palette.ink)
            }
            .lineLimit(1).minimumScaleFactor(0.7)
        case .mediumDual:
            HStack(alignment: .bottom, spacing: 4) {
                currentInfo
                VStack(alignment: .trailing, spacing: 3) {
                    caption("下一张", color: .white.opacity(0.85))
                    Text(next.map.name).font(.system(size: 20, weight: .bold))
                    Text(TimeFormat.clock.string(from: next.start))
                        .font(.system(size: 23, weight: .medium)).monospacedDigit()
                }
                .padding(15)
                .frame(maxWidth: .infinity, alignment: .trailing)
                .foregroundStyle(.white)
            }
            .lineLimit(1).minimumScaleFactor(0.7)
        case .largeList, .largeOverlay:
            WidgetSchedule(entry: entry, immersive: kind == .largeOverlay)
        }
    }

    private var currentInfo: some View {
        VStack(alignment: .leading, spacing: 3) {
            Spacer(minLength: 0)
            HStack(spacing: 5) {
                Circle().fill(Palette.dark.accent).frame(width: 6, height: 6)
                caption("当前地图", color: .white.opacity(0.9))
            }
            Text(current.map.name).font(.system(size: 20, weight: .bold))
            WidgetTimer(slot: current, size: 23)
        }
        .lineLimit(1).minimumScaleFactor(0.7)
        .foregroundStyle(.white)
        .padding(15)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomLeading)
    }

    private func caption(_ title: String, color: Color) -> some View {
        Text(title).font(.system(size: 11, weight: .semibold)).foregroundStyle(color)
    }
}

private struct WidgetBackground<Background: View>: ViewModifier {
    @ViewBuilder let background: () -> Background

    func body(content: Content) -> some View {
        if #available(iOS 17.0, *), Bundle.main.bundleURL.pathExtension == "appex" {
            content.containerBackground(for: .widget) { background() }
        } else {
            content.background { background() }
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
        .font(.system(size: size, weight: .medium))
        .monospacedDigit()
        .lineLimit(1)
        .minimumScaleFactor(0.65)
    }
}

struct WidgetScale: View {
    let slot: RotationSlot
    let color: Color

    var body: some View {
        if #available(iOS 16.0, *) {
            // 使用系统时间进度，刻度随倒计时前进，无需定时唤醒扩展。
            ProgressView(timerInterval: slot.start...slot.end, countsDown: false) {
                EmptyView()
            } currentValueLabel: {
                EmptyView()
            }
                .progressViewStyle(.linear)
                .labelsHidden()
                .tint(color)
                .frame(height: 10)
                .scaleEffect(x: 1, y: 2)
                .mask {
                    HStack(spacing: 3) {
                        ForEach(0..<21, id: \.self) { _ in
                            Capsule()
                        }
                    }
                }
                .accessibilityHidden(true)
        }
    }
}
