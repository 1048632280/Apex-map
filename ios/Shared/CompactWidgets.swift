import SwiftUI

struct SmallMapWidgetView: View {
    let current: RotationSlot
    let minimal: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 3) {
            if minimal {
                Text(current.map.name)
                    .font(.system(size: 12, weight: .semibold))
                    .opacity(0.9)
                WidgetTimer(slot: current, size: 31)
            } else {
                WidgetMapTitle(label: "当前地图", map: current.map, size: 18)
                WidgetTimer(slot: current, size: 23)
            }
        }
        .padding(14)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomLeading)
        .background { WidgetArtwork(map: current.map) }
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
            HStack(alignment: .bottom, spacing: 12) {
                currentInfo
                VStack(alignment: .trailing, spacing: 3) {
                    WidgetMapTitle(label: "下一张", map: next.map, size: 18, alignment: .trailing)
                    Text(TimeFormat.clock.string(from: next.start))
                        .font(.system(size: 22, weight: .semibold)).monospacedDigit()
                }
                .frame(maxWidth: .infinity, alignment: .bottomTrailing)
            }
            .padding(15)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottom)
            .background { WidgetArtwork(map: current.map, next: next.map) }
        } else {
            HStack(spacing: 0) {
                currentInfo
                    .padding(15)
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomLeading)
                    .background {
                        WidgetArtwork(map: current.map)
                            .overlay {
                                LinearGradient(colors: [.clear, palette.page],
                                               startPoint: UnitPoint(x: 0.72, y: 0.5), endPoint: .trailing)
                            }
                    }
                VStack(alignment: .leading, spacing: 4) {
                    Text("下一张")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(palette.secondary)
                    Text(next.map.name).font(.system(size: 18, weight: .bold))
                    Spacer(minLength: 4)
                    Text(TimeFormat.clock.string(from: next.start))
                        .font(.system(size: 25, weight: .semibold)).monospacedDigit()
                    Text("\(TimeFormat.clock.string(from: next.end)) 结束")
                        .font(.system(size: 12)).foregroundStyle(palette.secondary)
                }
                .padding(15)
                .frame(width: 132, alignment: .leading)
                .frame(maxHeight: .infinity)
                .foregroundStyle(palette.ink)
                .background(palette.page)
            }
        }
    }

    private var currentInfo: some View {
        VStack(alignment: .leading, spacing: 3) {
            WidgetMapTitle(label: "当前地图", map: current.map, size: paired ? 18 : 20)
            WidgetTimer(slot: current, size: paired ? 22 : 24)
        }
        .frame(maxWidth: .infinity, alignment: .bottomLeading)
    }
}
