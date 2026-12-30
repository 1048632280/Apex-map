import SwiftUI

struct MapPicker: View {
    let maps: [MapEntry]
    let selected: [MapEntry]
    let numbered: Bool
    let choose: (MapEntry) -> Void
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        let palette = Palette.forScheme(scheme)
        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 10), count: 3), spacing: 10) {
            ForEach(maps) { map in
                let position = selected.firstIndex(of: map)
                let shape = RoundedRectangle(cornerRadius: 14, style: .continuous)
                Button { choose(map) } label: {
                    MapImage(resource: map.thumb)
                        .frame(height: 92)
                        .overlay(LinearGradient(colors: [.black.opacity(0.07), .black.opacity(0.15), .black.opacity(0.86)],
                                                startPoint: .top, endPoint: .bottom))
                        .overlay(alignment: .bottom) {
                            Text(map.name)
                                .font(.subheadline.bold()).lineLimit(1).minimumScaleFactor(0.7)
                                .foregroundStyle(.white).padding(.bottom, 10)
                        }
                        .clipShape(shape)
                        .overlay {
                            if let position {
                                shape.strokeBorder(palette.accent, lineWidth: 2.5)
                                VStack {
                                    HStack {
                                        Spacer()
                                        Group {
                                            if numbered {
                                                Text("\(position + 1)")
                                            } else {
                                                Image(systemName: "checkmark")
                                            }
                                        }
                                        .font(.caption.bold())
                                        .foregroundStyle(palette.onAccent)
                                        .frame(width: 22, height: 22)
                                        .background(palette.accent, in: Circle())
                                    }
                                    Spacer()
                                }
                                .padding(8)
                            }
                        }
                }
                .buttonStyle(.plain)
                .accessibilityLabel(map.name)
                .accessibilityAddTraits(position == nil ? [] : .isSelected)
            }
        }
    }
}

struct SeasonEditor: View {
    @State var maps: [MapEntry]
    let save: ([MapEntry]) -> Void
    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        let palette = Palette.forScheme(scheme)
        VStack(spacing: 0) {
            SheetTitle(text: "赛季地图")
            ScrollView(showsIndicators: false) {
                MapPicker(maps: MapEntry.allCases, selected: maps, numbered: true) { map in
                    if let index = maps.firstIndex(of: map) {
                        maps.remove(at: index)
                    } else {
                        maps.append(map)
                    }
                }
                Text("轮换顺序")
                    .font(.subheadline.weight(.medium)).foregroundStyle(palette.secondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.top, 16)
                VStack(spacing: 0) {
                    ForEach(Array(maps.enumerated()), id: \.element.id) { index, map in
                        Divider()
                        HStack(spacing: 12) {
                            Text("\(index + 1)").monospacedDigit().foregroundStyle(palette.accent)
                            Text(map.name)
                            Spacer()
                            Button { maps.swapAt(index, index - 1) } label: {
                                Image(systemName: "chevron.up").frame(width: 44, height: 44)
                            }
                            .disabled(index == 0)
                            .accessibilityLabel("上移\(map.name)")
                            Button { maps.swapAt(index, index + 1) } label: {
                                Image(systemName: "chevron.down").frame(width: 44, height: 44)
                            }
                            .disabled(index == maps.count - 1)
                            .accessibilityLabel("下移\(map.name)")
                        }
                        .frame(minHeight: 48)
                    }
                }
            }
            Button("完成") { save(maps); dismiss() }
                .buttonStyle(PrimaryButtonStyle())
                .disabled(maps.isEmpty)
                .padding(.vertical, 12)
        }
        .padding(.horizontal, 22)
        .foregroundStyle(palette.ink)
        .tint(palette.accent)
        .background(palette.panel.ignoresSafeArea())
    }
}

struct DurationEditor: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var scheme
    @State private var hours: Int
    @State private var minutes: Int
    let save: (Int) -> Void

    init(seconds: Int, save: @escaping (Int) -> Void) {
        _hours = State(initialValue: seconds / 3600)
        _minutes = State(initialValue: seconds / 60 % 60)
        self.save = save
    }

    var body: some View {
        let palette = Palette.forScheme(scheme)
        VStack(spacing: 0) {
            SheetTitle(text: "每张地图时长")
            HStack {
                Picker("小时", selection: $hours) {
                    ForEach(0...12, id: \.self) { Text("\($0) 小时") }
                }
                Picker("分钟", selection: $minutes) {
                    ForEach(Array(stride(from: 0, to: 60, by: 5)), id: \.self) { Text("\($0) 分") }
                }
            }
            .pickerStyle(.wheel)
            Button("完成") {
                save(hours * 3600 + minutes * 60)
                dismiss()
            }
            .buttonStyle(PrimaryButtonStyle())
            .disabled(hours == 0 && minutes == 0)
            .padding(.vertical, 12)
        }
        .padding(.horizontal, 22)
        .foregroundStyle(palette.ink)
        .background(palette.panel.ignoresSafeArea())
        .durationHeight()
    }
}

private extension View {
    @ViewBuilder
    func durationHeight() -> some View {
        if #available(iOS 16.0, *) {
            presentationDetents([.height(370), .large])
        } else {
            self
        }
    }
}
