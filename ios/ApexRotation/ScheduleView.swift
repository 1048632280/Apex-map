import SwiftUI

struct ScheduleView: View {
    let config: RotationConfig
    let map: MapEntry?
    @State private var selected: MapEntry?
    @Environment(\.colorScheme) private var scheme

    private var palette: Palette { .forScheme(scheme) }

    var body: some View {
        VStack(spacing: 0) {
            SheetTitle(text: map == nil ? "未来 24 小时" : "地图时段")
            TimelineView(.everyMinute) { _ in
                let now = Date()
                let slots = RotationEngine.day(at: now, config: config)
                ScrollView(showsIndicators: false) {
                    if let map {
                        mapDetail(map, slots: slots.filter { $0.map == map }, now: now)
                    } else {
                        timetable(slots, now: now)
                    }
                }
            }
        }
        .padding(.horizontal, 22)
        .foregroundStyle(palette.ink)
        .background(palette.panel.ignoresSafeArea())
        .sheet(item: $selected) { ScheduleView(config: config, map: $0) }
        .scheduleHeight()
    }

    private func timetable(_ slots: [RotationSlot], now: Date) -> some View {
        LazyVStack(spacing: 0) {
            ForEach(slots) { slot in
                let current = slot == slots.first
                Button { selected = slot.map } label: {
                    HStack(spacing: 12) {
                        MapImage(resource: slot.map.thumb)
                            .frame(width: 62, height: 43)
                            .clipShape(RoundedRectangle(cornerRadius: 9, style: .continuous))
                        VStack(alignment: .leading, spacing: 4) {
                            Text(slot.map.name).font(.body.weight(.semibold))
                            Text(slot.map.english).font(.caption).foregroundStyle(palette.secondary)
                        }
                        Spacer(minLength: 0)
                        VStack(alignment: .trailing, spacing: 3) {
                            Text(TimeFormat.clock.string(from: slot.start))
                                .font(.headline).monospacedDigit()
                            Text(current ? "当前" : TimeFormat.day(slot.start, relativeTo: now))
                                .font(.caption)
                        }
                        .foregroundStyle(current ? palette.accent : palette.ink)
                    }
                    .padding(.vertical, 13)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                if slot != slots.last { Divider() }
            }
        }
        .padding(.bottom, 24)
    }

    private func mapDetail(_ map: MapEntry, slots: [RotationSlot], now: Date) -> some View {
        LazyVStack(alignment: .leading, spacing: 0) {
            MapImage(resource: map.art)
                .frame(height: 174)
                .overlay(LinearGradient(colors: [.clear, .black.opacity(0.82)], startPoint: .center, endPoint: .bottom))
                .overlay(alignment: .bottomLeading) {
                    VStack(alignment: .leading) {
                        Text(map.name).font(.title.bold())
                        Text(map.english).font(.subheadline)
                    }
                    .foregroundStyle(.white)
                    .padding(16)
                }
                .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
            Text("未来 24 小时").font(.subheadline).foregroundStyle(palette.secondary).padding(.vertical, 16)
            if slots.isEmpty { Text("暂无场次").padding(.top, 12) }
            ForEach(slots) { slot in
                Divider()
                HStack {
                    Text(slot.start <= now ? "当前" : TimeFormat.day(slot.start, relativeTo: now))
                        .foregroundStyle(slot.start <= now ? palette.accent : palette.secondary)
                    Spacer()
                    Text(TimeFormat.range(slot.start, slot.end)).monospacedDigit().font(.headline)
                }
                .padding(.vertical, 16)
            }
        }
        .padding(.bottom, 24)
    }
}

private extension View {
    @ViewBuilder
    func scheduleHeight() -> some View {
        if #available(iOS 16.0, *) {
            presentationDetents([.fraction(0.68), .large]).presentationDragIndicator(.visible)
        } else {
            self
        }
    }
}
