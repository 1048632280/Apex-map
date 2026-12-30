import SwiftUI

struct WidgetSchedule: View {
    let entry: RotationEntry
    let immersive: Bool
    @Environment(\.colorScheme) private var scheme

    private var palette: Palette { immersive ? .dark : .forScheme(scheme) }

    var body: some View {
        VStack(spacing: 0) {
            VStack(alignment: .leading, spacing: 4) {
                if !immersive { Spacer(minLength: 0) }
                Text(entry.current.map.name)
                    .font(.system(size: 24, weight: .bold))
                if immersive {
                    Text(entry.current.map.english.uppercased())
                        .font(.system(size: 11, weight: .semibold)).kerning(1.5)
                    Spacer(minLength: 0)
                }
                WidgetTimer(slot: entry.current, size: 30)
                WidgetScale(slot: entry.current, color: Palette.dark.accent)
            }
            .padding(.horizontal, 18)
            .padding(.vertical, 14)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
            .foregroundStyle(.white)
            .background {
                if !immersive {
                    MapImage(resource: entry.current.map.thumb)
                        .overlay(LinearGradient(colors: [.black.opacity(0.09), .black.opacity(0.83)],
                                                startPoint: .top, endPoint: .bottom))
                }
            }

            VStack(spacing: 0) {
                ForEach(entry.upcoming) { slot in
                    timelineRow(slot)
                }
            }
            .padding(.horizontal, 18)
            .padding(.top, immersive ? 0 : 6)
            .padding(.bottom, 10)
        }
        .lineLimit(1)
        .minimumScaleFactor(0.75)
    }

    private func timelineRow(_ slot: RotationSlot) -> some View {
        let first = slot == entry.upcoming.first
        let last = slot == entry.upcoming.last
        let color = first ? palette.accent : palette.ink
        return HStack(spacing: 10) {
            Text(TimeFormat.clock.string(from: slot.start))
                .font(.system(size: 15, weight: .semibold)).monospacedDigit()
                .frame(width: 46, alignment: .leading)
            VStack(spacing: 3) {
                Rectangle().fill(palette.secondary.opacity(first ? 0 : 0.45)).frame(width: 1)
                Circle().fill(first ? color : palette.secondary).frame(width: 6, height: 6)
                Rectangle().fill(palette.secondary.opacity(last ? 0 : 0.45)).frame(width: 1)
            }
            .accessibilityHidden(true)
            Text(slot.map.name).font(.system(size: 14, weight: .semibold))
            Spacer(minLength: 0)
            if first {
                Text("下一张").font(.system(size: 11))
            }
            MapImage(resource: slot.map.thumb)
                .frame(width: 45, height: 29)
                .clipShape(RoundedRectangle(cornerRadius: 7, style: .continuous))
        }
        .frame(height: 46)
        .foregroundStyle(color)
    }
}
