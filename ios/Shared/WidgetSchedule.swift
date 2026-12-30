import SwiftUI

struct WidgetSchedule: View {
    let entry: RotationEntry
    let panoramic: Bool
    @Environment(\.colorScheme) private var scheme

    private var palette: Palette { .forScheme(scheme) }
    private var current: RotationSlot { entry.current }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            if panoramic {
                MapImage(resource: current.map.thumb)
                    .overlay(LinearGradient(colors: [.clear, .black.opacity(0.8)],
                                            startPoint: UnitPoint(x: 0.5, y: 0.22), endPoint: .bottom))
                    .overlay(alignment: .bottomLeading) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(current.map.english.uppercased())
                                .font(.system(size: 11, weight: .semibold)).kerning(1.4)
                            Text(current.map.name).font(.system(size: 24, weight: .bold))
                        }
                        .foregroundStyle(.white)
                        .padding(.horizontal, 17)
                        .padding(.bottom, 12)
                    }
                HStack(spacing: 14) {
                    WidgetTimer(slot: current, size: 28)
                    WidgetProgress(slot: current)
                }
                .padding(.horizontal, 17)
                .padding(.vertical, 12)
                Divider().padding(.horizontal, 17)
                VStack(spacing: 0) {
                    ForEach(entry.upcoming) { slot in
                        HStack(spacing: 11) {
                            MapThumbnail(map: slot.map, radius: 7)
                                .frame(width: 46, height: 29)
                            Text(slot.map.name).font(.system(size: 15, weight: .semibold))
                            Spacer(minLength: 0)
                            Text(day(slot))
                                .font(.system(size: 11)).foregroundStyle(palette.secondary)
                            Text(TimeFormat.clock.string(from: slot.start))
                                .font(.system(size: 16, weight: .semibold)).monospacedDigit()
                        }
                        .foregroundStyle(slot == entry.upcoming.first ? palette.accent : palette.ink)
                        .frame(height: 43)
                    }
                }
                .padding(.horizontal, 17)
                .padding(.vertical, 8)
            } else {
                HStack(spacing: 14) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(current.map.name).font(.system(size: 21, weight: .bold))
                        WidgetTimer(slot: current, size: 29)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    MapThumbnail(map: current.map, radius: 14)
                        .overlay(alignment: .topLeading) {
                            MapBadge(title: "当前", active: true).padding(8)
                        }
                }
                .padding(.bottom, 12)
                WidgetProgress(slot: current)
                ForEach(entry.upcoming) { slot in
                    timelineRow(slot).frame(height: 52)
                }
            }
        }
        .padding(panoramic ? 0 : 16)
        .lineLimit(1)
        .minimumScaleFactor(0.7)
    }

    private func day(_ slot: RotationSlot) -> String {
        let date = TimeFormat.day(slot.start, relativeTo: entry.date)
        return slot == entry.upcoming.first && date == "今天" ? "下一张" : date
    }

    private func timelineRow(_ slot: RotationSlot) -> some View {
        let first = slot == entry.upcoming.first
        let last = slot == entry.upcoming.last
        let color = first ? palette.accent : palette.ink
        return HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
                Text(TimeFormat.clock.string(from: slot.start))
                    .font(.system(size: 16, weight: .semibold)).monospacedDigit()
                Text(day(slot)).font(.system(size: 11)).foregroundStyle(palette.secondary)
            }
            .frame(width: 49, alignment: .leading)
            VStack(spacing: 3) {
                Rectangle().fill(palette.secondary.opacity(first ? 0 : 0.38)).frame(width: 1)
                Circle().fill(first ? color : palette.secondary).frame(width: 7, height: 7)
                Rectangle().fill(palette.secondary.opacity(last ? 0 : 0.38)).frame(width: 1)
            }
            .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text(slot.map.name).font(.system(size: 15, weight: .semibold))
                Text(slot.map.english).font(.system(size: 11)).foregroundStyle(palette.secondary)
            }
            Spacer(minLength: 0)
            MapThumbnail(map: slot.map).frame(width: 60, height: 38)
        }
        .foregroundStyle(color)
    }
}
