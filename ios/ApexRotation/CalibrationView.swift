import SwiftUI

struct CalibrationDraft {
    var maps: [MapEntry]
    var current: MapEntry?
    var end: Date
    var duration: Int

    init(config: RotationConfig?, now: Date) {
        let slot = config.flatMap { RotationEngine.slot(at: now, config: $0) }
        maps = config?.maps ?? MapEntry.allCases
        current = slot?.map
        duration = config?.secondsPerMap ?? RotationConfig.defaultDuration
        end = slot?.end ?? now.addingTimeInterval(Double(duration))
    }

    mutating func updateSeason(_ selection: [MapEntry]) {
        maps = selection
        if let current, !maps.contains(current) { self.current = nil }
    }

    func configuration(at now: Date) -> RotationConfig? {
        guard let current, let index = maps.firstIndex(of: current),
              let date = RotationEngine.nextSwitch(for: end, now: now),
              RotationEngine.isPlausible(nextSwitchAt: date, now: now, secondsPerMap: duration)
        else { return nil }
        let anchor = RotationEngine.anchor(currentMapIndex: index, nextSwitchAt: date, secondsPerMap: duration)
        return RotationConfig(maps: maps, secondsPerMap: duration, anchor: anchor)
    }
}

struct CalibrationView: View {
    @ObservedObject var store: ConfigStore
    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var scheme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var draft: CalibrationDraft
    @State private var editor: Editor?
    @State private var field: TimeField?

    private enum Editor: String, Identifiable {
        case season, widgets
        var id: String { rawValue }
    }

    private enum TimeField: String {
        case end = "本轮结束时间"
        case duration = "每张地图时长"
    }

    private var palette: Palette { .forScheme(scheme) }

    init(store: ConfigStore) {
        self.store = store
        _draft = State(initialValue: CalibrationDraft(config: store.config, now: .now))
    }

    var body: some View {
        VStack(spacing: 0) {
            SheetTitle(text: "校准轮换")
            ScrollViewReader { scroll in
                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 0) {
                        Text("当前地图").font(.subheadline.weight(.medium)).foregroundStyle(palette.secondary)
                            .padding(.vertical, 12)
                        MapPicker(maps: draft.maps, selected: draft.current.map { [$0] } ?? [], numbered: false) {
                            draft.current = $0
                            field = nil
                        }
                        .padding(.bottom, 20)

                        timeRow(.end, value: TimeFormat.clock.string(from: draft.end))
                        timeRow(.duration, value: TimeFormat.duration(seconds: draft.duration))
                        row("赛季地图与顺序", value: "\(draft.maps.count) 张", editor: .season)
                        row("桌面小组件", editor: .widgets)
                    }
                }
                .onChange(of: field) { value in
                    guard let value else { return }
                    withAnimation(reduceMotion ? nil : .easeInOut(duration: 0.22)) {
                        scroll.scrollTo(value, anchor: .bottom)
                    }
                }
            }
            TimelineView(.everyMinute) { _ in
                let valid = draft.configuration(at: .now) != nil
                if draft.current != nil && !valid && field == nil {
                    Text("结束时间超出本轮时长").font(.footnote).foregroundStyle(.red)
                }
                Button("应用校准") {
                    field = nil
                    if let config = draft.configuration(at: .now), store.save(config) { dismiss() }
                }
                .buttonStyle(PrimaryButtonStyle())
                .disabled(draft.current == nil || (!valid && field == nil))
                .padding(.vertical, 12)
            }
        }
        .padding(.horizontal, 22)
        .foregroundStyle(palette.ink)
        .background(palette.panel.ignoresSafeArea())
        .tint(palette.accent)
        .sheet(item: $editor) { page in
            switch page {
            case .season:
                SeasonEditor(maps: draft.maps) { draft.updateSeason($0) }
            case .widgets:
                WidgetGallery(config: draft.configuration(at: .now) ?? store.config, scheme: scheme)
            }
        }
        .alert(store.error ?? "", isPresented: Binding(
            get: { store.error != nil }, set: { if !$0 { store.error = nil } }
        )) { Button("好") { store.error = nil } }
        .calibrationHeight(expanded: draft.maps.count > 3)
    }

    private func timeRow(_ item: TimeField, value: String) -> some View {
        let expanded = field == item
        return VStack(spacing: 0) {
            Divider()
            Button {
                withAnimation(reduceMotion ? nil : .easeInOut(duration: 0.22)) {
                    field = expanded ? nil : item
                }
            } label: {
                HStack {
                    Text(item.rawValue).font(.body.weight(.medium))
                    Spacer()
                    Text(value)
                        .font(.headline).monospacedDigit()
                        .foregroundStyle(expanded ? palette.accent : palette.ink)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 8)
                        .background(expanded ? palette.accent.opacity(0.13) : palette.fill,
                                    in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                }
                .frame(minHeight: 64)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            if expanded {
                switch item {
                case .end:
                    DatePicker("结束时间", selection: $draft.end, displayedComponents: .hourAndMinute)
                        .datePickerStyle(.wheel)
                        .labelsHidden()
                        .environment(\.locale, Locale(identifier: "zh_CN"))
                        .frame(maxWidth: .infinity)
                case .duration:
                    DurationPicker(seconds: $draft.duration)
                }
            }
        }
        .id(item)
    }

    private func row(_ title: String, value: String = "", editor: Editor) -> some View {
        VStack(spacing: 0) {
            Divider()
            Button {
                field = nil
                self.editor = editor
            } label: {
                HStack(spacing: 8) {
                    Text(title)
                    Spacer()
                    if !value.isEmpty { Text(value).font(.subheadline).foregroundStyle(palette.secondary) }
                    Image(systemName: "chevron.right").font(.caption.bold()).foregroundStyle(palette.secondary)
                }
                .frame(minHeight: 58)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
        }
    }
}

private extension View {
    @ViewBuilder
    func calibrationHeight(expanded: Bool) -> some View {
        if #available(iOS 16.0, *) {
            presentationDetents([.height(expanded ? 675 : 560), .large]).presentationDragIndicator(.visible)
        } else {
            self
        }
    }
}
