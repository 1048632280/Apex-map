import SwiftUI

struct MainView: View {
    @StateObject private var store = ConfigStore()
    @AppStorage("themeMode") private var theme: ThemeMode = .system
    @Environment(\.colorScheme) private var scheme
    @State private var page: HomePage?

    var body: some View {
        TimelineView(.periodic(from: .now, by: 1)) { context in
            Dashboard(config: store.config, now: context.date, open: { page = $0 }) {
                theme = (theme.colorScheme ?? scheme) == .dark ? .light : .dark
            }
        }
        .preferredColorScheme(theme.colorScheme)
        .sheet(item: $page) { destination in
            switch destination {
            case .settings:
                CalibrationView(store: store)
            case .schedule, .map:
                if let config = store.config {
                    ScheduleView(config: config, map: destination.selectedMap)
                }
            }
        }
        .task {
            if store.config == nil { page = .settings }
        }
    }
}

enum HomePage: Identifiable {
    case settings, schedule, map(MapEntry)

    var selectedMap: MapEntry? {
        if case .map(let entry) = self { return entry }
        return nil
    }

    var id: String {
        switch self {
        case .settings: return "settings"
        case .schedule: return "schedule"
        case .map(let entry): return entry.id
        }
    }
}

struct Dashboard: View {
    let config: RotationConfig?
    let now: Date
    let open: (HomePage) -> Void
    let toggleTheme: () -> Void

    @Environment(\.colorScheme) private var scheme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dynamicTypeSize) private var typeSize
    private var palette: Palette { .forScheme(scheme) }
    private var transition: Animation? { reduceMotion ? nil : .easeInOut(duration: 0.3) }

    var body: some View {
        GeometryReader { proxy in
            let size = proxy.size
            let slots = config.map { RotationEngine.upcoming(at: now, config: $0, count: 4) } ?? []
            let compact = size.height < 680
            let inset: CGFloat = size.width < 360 ? 18 : 24
            let scroll = typeSize >= .xxxLarge || size.height < 530
            ZStack(alignment: .top) {
                backdrop(map: slots.first?.map ?? .district,
                         height: size.height * 0.51 + proxy.safeAreaInsets.top,
                         top: proxy.safeAreaInsets.top)
                if let current = slots.first {
                    let rows = Array(slots.dropFirst())
                    let content = rotation(current: current, rows: rows, compact: compact)
                        .padding(.horizontal, inset)
                        .padding(.bottom, compact ? 8 : 16)
                        .frame(minHeight: size.height, alignment: .bottom)
                    if scroll {
                        ScrollView { content.padding(.top, 70) }
                    } else {
                        content
                    }
                } else {
                    Button("校准轮换") { open(.settings) }
                        .buttonStyle(PrimaryButtonStyle())
                        .padding(.horizontal, inset)
                        .frame(maxHeight: .infinity)
                }
                header.padding(.horizontal, inset - 4).padding(.top, 4)
            }
            .foregroundStyle(palette.ink)
            .frame(width: size.width, height: size.height, alignment: .top)
            .background(palette.page.ignoresSafeArea())
        }
        .animation(transition, value: scheme)
    }

    private func backdrop(map: MapEntry, height: CGFloat, top: CGFloat) -> some View {
        MapImage(resource: map.art)
            .id(map.id)
            .transition(.opacity)
            .animation(transition, value: map.id)
            .overlay {
                LinearGradient(stops: [
                    .init(color: palette.page.opacity(0.87), location: 0),
                    .init(color: palette.page.opacity(0.48), location: 0.20),
                    .init(color: .clear, location: 0.36),
                    .init(color: palette.page.opacity(0.10), location: 0.44),
                    .init(color: palette.page.opacity(0.86), location: 0.63),
                    .init(color: palette.page, location: 0.95)
                ], startPoint: .top, endPoint: .bottom)
            }
            .frame(height: height)
            .offset(y: -top)
            .allowsHitTesting(false)
    }

    private var header: some View {
        HStack {
            CircleAction(icon: "slider.horizontal.3", title: "设置") { open(.settings) }
            Spacer()
            HStack(spacing: 7) {
                if let logo = UIImage(named: "apex-icon-192") {
                    Image(uiImage: logo).resizable().frame(width: 18, height: 18)
                        .accessibilityHidden(true)
                }
                Text("APEX MAP")
                    .font(.system(size: 12, weight: .black))
                    .kerning(1.7)
                    .lineLimit(1)
            }
            .shadow(color: palette.page, radius: 4)
            Spacer()
            CircleAction(icon: scheme == .dark ? "sun.max" : "moon",
                         title: scheme == .dark ? "切换到浅色" : "切换到深色", action: toggleTheme)
        }
        .frame(height: 44)
    }

    private func rotation(current: RotationSlot, rows: [RotationSlot], compact: Bool) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            Button { open(.map(current.map)) } label: {
                VStack(alignment: .leading, spacing: 6) {
                    Spacer(minLength: 0)
                    HStack(spacing: 9) {
                        Circle().fill(palette.accent).frame(width: 8, height: 8)
                            .background(Circle().fill(palette.accent.opacity(0.18)).padding(-4))
                        Text("当前地图").font(.footnote.weight(.semibold)).kerning(1)
                    }
                    .foregroundStyle(palette.accent)
                    HStack(alignment: .firstTextBaseline, spacing: 12) {
                        Text(current.map.name)
                            .font(.system(size: compact ? 32 : 38, weight: .bold))
                            .layoutPriority(1)
                        Text(current.map.english.uppercased())
                            .font(.system(size: 12, weight: .semibold))
                            .kerning(1.6)
                            .foregroundStyle(palette.secondary)
                    }
                    .lineLimit(1)
                    .minimumScaleFactor(0.73)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("当前地图，\(current.map.name)")
            .accessibilityHint("查看地图时段")
            .padding(.top, 52)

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

            HStack {
                Text("轮换时间表").font(.headline).accessibilityAddTraits(.isHeader)
                Spacer()
                Button { open(.schedule) } label: {
                    HStack(spacing: 4) {
                        Text("未来 24 小时")
                        Image(systemName: "chevron.right").font(.caption.weight(.semibold))
                    }
                    .font(.footnote).foregroundStyle(palette.secondary)
                    .frame(minHeight: 44)
                }
            }
            .padding(.top, compact ? 12 : 27)

            ForEach(rows) { slot in
                Button { open(.map(slot.map)) } label: {
                    TimelineRow(slot: slot, now: now, first: slot == rows.first,
                                last: slot == rows.last, compact: compact)
                }
                .buttonStyle(.plain)
            }
        }
    }
}

private struct ScaleBar: View {
    let progress: Double
    let palette: Palette

    var body: some View {
        Canvas { context, size in
            let width = size.width - 4
            let position = width * progress
            for index in 0...60 {
                let x = CGFloat(index) / 60 * width
                let height: CGFloat = index.isMultiple(of: 5) ? 16 : 9
                let rect = CGRect(x: x + 1, y: (size.height - height) / 2, width: 2, height: height)
                context.fill(Path(roundedRect: rect, cornerRadius: 1),
                             with: .color(x <= position ? palette.accent : palette.track))
            }
            let marker = CGRect(x: position, y: 0, width: 4, height: size.height)
            context.fill(Path(roundedRect: marker, cornerRadius: 2), with: .color(palette.ink))
        }
        .accessibilityHidden(true)
    }
}
