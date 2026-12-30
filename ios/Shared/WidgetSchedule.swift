import SwiftUI

struct WidgetSchedule: View {
    let entry: RotationEntry
    let immersive: Bool
    @Environment(\.colorScheme) private var scheme

    private var palette: Palette { .forScheme(scheme) }
    private var current: RotationSlot { entry.current }

    var body: some View {
        if immersive {
            VStack(alignment: .leading, spacing: 0) {
                WidgetMapTitle(label: "当前地图", map: current.map, size: 23)
                    .foregroundStyle(.white)
                Spacer(minLength: 4)
                WidgetTimer(slot: current, size: 31)
                rows.padding(.top, 9)
            }
            .padding(.horizontal, 17)
            .padding(.top, 17)
            .padding(.bottom, 10)
            .background { WidgetArtwork(map: current.map, immersive: true) }
        } else {
            VStack(spacing: 0) {
                VStack(alignment: .leading, spacing: 3) {
                    WidgetMapTitle(label: "当前地图", map: current.map, size: 21)
                    WidgetTimer(slot: current, size: 27)
                }
                .padding(16)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomLeading)
                .background {
                    WidgetArtwork(map: current.map)
                        .overlay {
                            LinearGradient(colors: [.clear, palette.panel],
                                           startPoint: UnitPoint(x: 0.5, y: 0.83), endPoint: .bottom)
                        }
                }
                rows
                    .padding(.horizontal, 17)
                    .padding(.vertical, 9)
            }
        }
    }

    private var rows: some View {
        VStack(spacing: 0) {
            ForEach(entry.upcoming) { slot in
                let first = slot == entry.upcoming.first
                let last = slot == entry.upcoming.last
                HStack(spacing: 10) {
                    Text(TimeFormat.clock.string(from: slot.start))
                        .font(.system(size: 14, weight: .semibold)).monospacedDigit()
                        .frame(width: 44, alignment: .leading)
                    if !immersive {
                        VStack(spacing: 3) {
                            Rectangle().fill(first ? .clear : palette.rule).frame(width: 1)
                            Circle().fill(first ? palette.accent : palette.secondary).frame(width: 6, height: 6)
                            Rectangle().fill(last ? .clear : palette.rule).frame(width: 1)
                        }
                        .accessibilityHidden(true)
                    }
                    MapImage(resource: slot.map.thumb)
                        .frame(width: 37, height: 26)
                        .clipShape(RoundedRectangle(cornerRadius: 6, style: .continuous))
                    Text(slot.map.name).font(.system(size: 14, weight: .semibold))
                    Spacer(minLength: 2)
                    if first {
                        Text("下一张").font(.system(size: 11, weight: .medium))
                    } else if !Calendar.current.isDate(slot.start, inSameDayAs: entry.date) {
                        Text(TimeFormat.day(slot.start, relativeTo: entry.date)).font(.system(size: 11))
                    }
                }
                .frame(height: immersive ? 41 : 44)
                .foregroundStyle(first && !immersive ? palette.accent : palette.ink)
                if immersive && !last {
                    Rectangle().fill(palette.ink.opacity(0.17)).frame(height: 0.5)
                }
            }
        }
    }
}
