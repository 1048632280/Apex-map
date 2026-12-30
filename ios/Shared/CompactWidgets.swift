import SwiftUI

struct SmallMapWidgetView: View {
    let current: RotationSlot
    let minimal: Bool
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        let palette = Palette.forScheme(scheme)
        if minimal {
            VStack(alignment: .leading, spacing: 0) {
                HStack(spacing: 7) {
                    MapThumbnail(map: current.map, radius: 8).frame(width: 33, height: 33)
                    Text(current.map.name)
                        .font(.system(size: 15, weight: .semibold))
                        .lineLimit(1).minimumScaleFactor(0.74)
                }
                Spacer(minLength: 4)
                WidgetTimer(slot: current, size: 31)
                    .foregroundStyle(palette.accent)
                Spacer(minLength: 5)
                WidgetProgress(slot: current)
            }
            .padding(14)
        } else {
            VStack(alignment: .leading, spacing: 0) {
                MapImage(resource: current.map.thumb)
                    .overlay(alignment: .topLeading) {
                        MapBadge(title: "当前", active: true).padding(11)
                    }
                VStack(alignment: .leading, spacing: 2) {
                    Text(current.map.name)
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(palette.accent)
                    WidgetTimer(slot: current, size: 25)
                }
                .padding(.horizontal, 14)
                .padding(.top, 8)
                .padding(.bottom, 12)
            }
        }
    }
}

struct MediumMapWidgetView: View {
    let current: RotationSlot
    let next: RotationSlot
    let paired: Bool
    @Environment(\.colorScheme) private var scheme

    private var palette: Palette { .forScheme(scheme) }

    var body: some View {
        if paired {
            HStack(spacing: 10) {
                column(current, active: true)
                column(next, active: false)
            }
            .padding(11)
        } else {
            HStack(spacing: 0) {
                MapImage(resource: current.map.thumb)
                    .overlay(LinearGradient(colors: [.clear, .black.opacity(0.82)],
                                            startPoint: UnitPoint(x: 0.5, y: 0.28), endPoint: .bottom))
                    .overlay(alignment: .bottomLeading) {
                        VStack(alignment: .leading, spacing: 3) {
                            Text(current.map.name).font(.system(size: 19, weight: .bold))
                            WidgetTimer(slot: current, size: 24)
                        }
                        .foregroundStyle(.white)
                        .padding(14)
                    }
                VStack(alignment: .leading, spacing: 3) {
                    HStack(spacing: 6) {
                        Text("下一张").font(.system(size: 12, weight: .medium))
                            .foregroundStyle(palette.secondary)
                        Spacer(minLength: 0)
                        MapThumbnail(map: next.map, radius: 7).frame(width: 40, height: 26)
                    }
                    Text(next.map.name).font(.system(size: 18, weight: .bold))
                    Spacer(minLength: 2)
                    Text(TimeFormat.clock.string(from: next.start))
                        .font(.system(size: 27, weight: .semibold, design: .rounded))
                        .monospacedDigit().foregroundStyle(palette.accent)
                    Text("\(TimeFormat.clock.string(from: next.end)) 结束")
                        .font(.system(size: 11)).foregroundStyle(palette.secondary)
                }
                .padding(14)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
            }
            .lineLimit(1).minimumScaleFactor(0.72)
        }
    }

    private func column(_ slot: RotationSlot, active: Bool) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            MapThumbnail(map: slot.map, radius: 13)
                .overlay(alignment: .topLeading) {
                    MapBadge(title: active ? "当前" : "下一张", active: active).padding(7)
                }
            VStack(alignment: .leading, spacing: 2) {
                Text(slot.map.name)
                    .font(.system(size: 15, weight: .semibold))
                if active {
                    WidgetTimer(slot: slot, size: 21).foregroundStyle(palette.accent)
                } else {
                    Text("\(TimeFormat.clock.string(from: slot.start)) 开始")
                        .font(.system(size: 17, weight: .medium, design: .rounded))
                        .monospacedDigit()
                        .foregroundStyle(palette.secondary)
                        .frame(height: 25, alignment: .center)
                }
            }
            .padding(.horizontal, 4)
        }
        .lineLimit(1).minimumScaleFactor(0.72)
        .frame(maxWidth: .infinity)
    }
}
