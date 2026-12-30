import SwiftUI

struct CalibrationView: View {
    @ObservedObject var store: ConfigStore
    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var scheme
    @State private var maps: [MapEntry]
    @State private var current: MapEntry?
    @State private var end: Date
    @State private var duration: Int
    @State private var editor: Editor?
    @State private var confirmReset = false
    @State private var copied = false

    private enum Editor: String, Identifiable {
        case season, duration, widgets
        var id: String { rawValue }
    }

    private var palette: Palette { .forScheme(scheme) }

    init(store: ConfigStore) {
        self.store = store
        let now = Date()
        let slot = store.config.flatMap { RotationEngine.slot(at: now, config: $0) }
        let seconds = store.config?.secondsPerMap ?? RotationConfig.defaultDuration
        _maps = State(initialValue: store.config?.maps ?? MapEntry.allCases)
        _current = State(initialValue: slot?.map)
        _end = State(initialValue: slot?.end ?? now.addingTimeInterval(Double(seconds)))
        _duration = State(initialValue: seconds)
    }

    var body: some View {
        VStack(spacing: 0) {
            SheetTitle(text: "校准轮换")
                .overlay(alignment: .leading) { dataMenu.padding(.top, 8) }
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 0) {
                    Text("当前地图").font(.subheadline.weight(.medium)).foregroundStyle(palette.secondary)
                        .padding(.vertical, 12)
                    MapPicker(maps: maps, selected: current.map { [$0] } ?? [], numbered: false) {
                        current = $0
                    }
                    .padding(.bottom, 20)

                    Divider()
                    HStack {
                        Text("本轮结束时间").font(.body.weight(.medium))
                        Spacer()
                        DatePicker("结束时间", selection: $end, displayedComponents: .hourAndMinute)
                            .labelsHidden()
                            .environment(\.locale, Locale(identifier: "zh_CN"))
                    }
                    .frame(minHeight: 68)
                    row("赛季地图与顺序", value: "\(maps.count) 张") { editor = .season }
                    row("每张地图时长", value: TimeFormat.duration(seconds: duration)) { editor = .duration }
                    row("桌面小组件", icon: "square.grid.2x2") { editor = .widgets }
                }
            }
            TimelineView(.everyMinute) { _ in
                let valid = configuration(at: .now) != nil
                if current != nil && !valid {
                    Text("结束时间超出本轮时长").font(.footnote).foregroundStyle(.red)
                }
                Button("应用校准") {
                    if let config = configuration(at: .now), store.save(config) { dismiss() }
                }
                .buttonStyle(PrimaryButtonStyle())
                .disabled(!valid)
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
                SeasonEditor(maps: maps) { selection in
                    maps = selection
                    if let current, !maps.contains(current) { self.current = nil }
                }
            case .duration:
                DurationEditor(seconds: duration) { value in
                    duration = value
                    if let date = RotationEngine.nextSwitch(for: end, now: .now),
                       !RotationEngine.isPlausible(nextSwitchAt: date, now: .now, secondsPerMap: value) {
                        end = Date.now.addingTimeInterval(Double(value))
                    }
                }
            case .widgets:
                WidgetGallery(config: configuration(at: .now) ?? store.config)
            }
        }
        .confirmationDialog("重置轮换", isPresented: $confirmReset, titleVisibility: .visible) {
            Button("重置", role: .destructive) {
                if store.save(nil) {
                    maps = MapEntry.allCases
                    current = nil
                    duration = RotationConfig.defaultDuration
                    end = Date.now.addingTimeInterval(Double(duration))
                }
            }
        }
        .alert(store.error ?? "", isPresented: Binding(
            get: { store.error != nil }, set: { if !$0 { store.error = nil } }
        )) { Button("好") { store.error = nil } }
        .calibrationHeight(expanded: maps.count > 3)
    }

    private func configuration(at now: Date) -> RotationConfig? {
        guard let current, let index = maps.firstIndex(of: current),
              let date = RotationEngine.nextSwitch(for: end, now: now),
              RotationEngine.isPlausible(nextSwitchAt: date, now: now, secondsPerMap: duration)
        else { return nil }
        let anchor = RotationEngine.anchor(currentMapIndex: index, nextSwitchAt: date, secondsPerMap: duration)
        return RotationConfig(maps: maps, secondsPerMap: duration, anchor: anchor)
    }

    private func row(_ title: String, value: String = "", icon: String? = nil,
                     action: @escaping () -> Void) -> some View {
        VStack(spacing: 0) {
            Divider()
            Button(action: action) {
                HStack(spacing: 8) {
                    if let icon { Image(systemName: icon) }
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

    private var dataMenu: some View {
        Menu {
            Button("复制配置 JSON") {
                if let config = store.config, let data = try? SharedConfig.encode(config) {
                    UIPasteboard.general.string = String(decoding: data, as: UTF8.self)
                    copied = true
                }
            }
            .disabled(store.config == nil)
            Button("从剪贴板导入") {
                guard let text = UIPasteboard.general.string,
                      let config = try? SharedConfig.decode(Data(text.utf8)) else {
                    store.error = "配置无效"
                    return
                }
                if store.save(config) { dismiss() }
            }
            Button("重置轮换", role: .destructive) { confirmReset = true }
        } label: {
            Image(systemName: copied ? "checkmark" : "ellipsis")
                .frame(width: 44, height: 44)
                .contentShape(Rectangle())
        }
        .accessibilityLabel("配置管理")
        .task(id: copied) {
            guard copied else { return }
            try? await Task.sleep(nanoseconds: 1_500_000_000)
            copied = false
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
