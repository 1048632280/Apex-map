import SwiftUI

struct MainView: View {
    @StateObject private var store = ConfigStore()
    @AppStorage("themeMode") private var theme: ThemeMode = .system
    @Environment(\.colorScheme) private var systemScheme
    @State private var showSettings = false

    private var scheme: ColorScheme { theme.colorScheme ?? systemScheme }

    var body: some View {
        TimelineView(.periodic(from: .now, by: 1)) { context in
            Dashboard(config: store.config, now: context.date, openSettings: { showSettings = true }) {
                theme = scheme == .dark ? .light : .dark
            }
        }
        .environment(\.colorScheme, scheme)
        .sheet(isPresented: $showSettings) {
            CalibrationView(store: store, systemScheme: systemScheme)
                .preferredColorScheme(scheme)
        }
        .task { showSettings = store.config == nil }
    }
}

struct Dashboard: View {
    let config: RotationConfig?
    let now: Date
    let openSettings: () -> Void
    let toggleTheme: () -> Void

    @Environment(\.colorScheme) private var scheme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dynamicTypeSize) private var typeSize
    private var palette: Palette { .forScheme(scheme) }

    var body: some View {
        GeometryReader { proxy in
            let size = proxy.size
            let slots = config.map { RotationEngine.upcoming(at: now, config: $0, count: 4) } ?? []
            let compact = size.height < 680
            let inset: CGFloat = size.width < 360 ? 18 : 24
            ZStack(alignment: .top) {
                if let current = slots.first {
                    let content = rotation(current, rows: Array(slots.dropFirst()), compact: compact)
                        .padding(.horizontal, inset)
                        .padding(.bottom, compact ? 8 : 16)
                        .frame(minHeight: size.height, alignment: .bottom)
                    if typeSize >= .xxxLarge || size.height < 550 {
                        ScrollView { content.padding(.top, 60) }
                    } else {
                        content
                    }
                } else {
                    Button("校准轮换", action: openSettings)
                        .buttonStyle(PrimaryButtonStyle())
                        .padding(.horizontal, inset)
                        .frame(maxHeight: .infinity)
                }
                header.padding(.horizontal, inset - 4).padding(.top, 4)
            }
            .frame(width: size.width, height: size.height, alignment: .top)
            .foregroundStyle(palette.ink)
            .background(alignment: .top) {
                backdrop(slots.first?.map ?? .district)
                    .frame(height: size.height * 0.62 + proxy.safeAreaInsets.top)
                    .offset(y: -proxy.safeAreaInsets.top)
            }
            .background(palette.page.ignoresSafeArea())
        }
        .animation(reduceMotion ? nil : .easeInOut(duration: 0.35), value: scheme)
    }

    private func backdrop(_ map: MapEntry) -> some View {
        MapImage(resource: map.art)
            .overlay {
                // 顶部使用相同的中性暗部，浅色主题只在地图下方融入页面。
                LinearGradient(colors: [.black.opacity(0.53), .clear],
                               startPoint: .top, endPoint: UnitPoint(x: 0.5, y: 0.32))
                palette.page.mask {
                    LinearGradient(stops: [
                        .init(color: .clear, location: 0.39),
                        .init(color: .black.opacity(0.58), location: 0.57),
                        .init(color: .black.opacity(0.74), location: 0.76),
                        .init(color: .black, location: 1)
                    ], startPoint: .top, endPoint: .bottom)
                }
                palette.page.opacity(0.48).mask {
                    LinearGradient(colors: [.black, .clear], startPoint: .leading, endPoint: .trailing)
                        .mask(LinearGradient(colors: [.clear, .black],
                                             startPoint: UnitPoint(x: 0.5, y: 0.4),
                                             endPoint: UnitPoint(x: 0.5, y: 0.61)))
                }
            }
            .allowsHitTesting(false)
    }

    private var header: some View {
        HStack {
            Button(action: openSettings) { Image(systemName: "slider.horizontal.3") }
                .accessibilityLabel("设置")
            Spacer()
            HStack(spacing: 7) {
                if let logo = UIImage(named: "apex-icon-192") {
                    Image(uiImage: logo).resizable().frame(width: 18, height: 18)
                        .accessibilityHidden(true)
                }
                Text("APEX MAP")
                    .font(.system(size: 12, weight: .black))
                    .kerning(1.7)
            }
            .foregroundStyle(.white)
            .shadow(color: .black.opacity(0.65), radius: 4, y: 1)
            Spacer()
            ThemeButton(scheme: scheme, toggle: toggleTheme)
        }
        .buttonStyle(CircleButtonStyle(onMap: true))
        .frame(height: 44)
    }

    private func rotation(_ current: RotationSlot, rows: [RotationSlot], compact: Bool) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            Spacer(minLength: 60)
            HStack(spacing: 9) {
                Circle().fill(palette.accent).frame(width: 8, height: 8)
                    .background(Circle().fill(palette.accent.opacity(0.18)).padding(-4))
                Text("当前地图").font(.footnote.weight(.semibold)).kerning(1)
            }
            .foregroundStyle(palette.accent)
            .shadow(color: palette.page, radius: 3)
            HStack(alignment: .firstTextBaseline, spacing: 12) {
                Text(current.map.name)
                    .font(.system(size: compact ? 32 : 38, weight: .bold))
                    .layoutPriority(1)
                Text(current.map.english.uppercased())
                    .font(.system(size: 12, weight: .semibold))
                    .kerning(1.6)
                    .foregroundStyle(palette.ink.opacity(0.83))
            }
            .lineLimit(1)
            .minimumScaleFactor(0.73)
            .padding(.top, 6)

            Text(TimeFormat.countdown(current.remaining(at: now)))
                .font(.system(size: compact ? 58 : 70, weight: .regular)).monospacedDigit()
                .tracking(-2)
                .lineLimit(1)
                .minimumScaleFactor(0.65)
                .padding(.top, compact ? 2 : 6)
                .accessibilityLabel("剩余 \(TimeFormat.countdown(current.remaining(at: now)))")

            ScaleBar(progress: current.progress(at: now), palette: palette)
                .frame(height: 24)
                .padding(.top, compact ? 8 : 15)

            HStack {
                Text(TimeFormat.clock.string(from: current.start))
                Spacer()
                Text(TimeFormat.clock.string(from: current.end))
            }
            .font(.subheadline.bold()).monospacedDigit()
            .foregroundStyle(palette.secondary)
            .padding(.top, 7)

            Text("轮换时间表")
                .font(.headline).accessibilityAddTraits(.isHeader)
                .padding(.top, compact ? 21 : 32)
                .padding(.bottom, compact ? 6 : 10)

            ForEach(rows) { slot in
                TimelineRow(slot: slot, now: now, first: slot == rows.first,
                            last: slot == rows.last, compact: compact)
            }
        }
    }
}

private struct ScaleBar: View {
    let progress: Double
    let palette: Palette

    var body: some View {
        LinearGradient(stops: [
            .init(color: palette.accent, location: progress),
            .init(color: palette.track, location: progress)
        ], startPoint: .leading, endPoint: .trailing)
        .mask {
            Canvas { context, size in
                for index in 0...60 {
                    let x = CGFloat(index) / 60 * (size.width - 4)
                    let height: CGFloat = index.isMultiple(of: 5) ? 16 : 9
                    let rect = CGRect(x: x + 1, y: (size.height - height) / 2, width: 2, height: height)
                    context.fill(Path(roundedRect: rect, cornerRadius: 1), with: .color(.white))
                }
            }
        }
        .overlay {
            GeometryReader { proxy in
                Capsule().fill(palette.ink).frame(width: 4)
                    .offset(x: (proxy.size.width - 4) * progress)
            }
        }
        .accessibilityHidden(true)
    }
}
