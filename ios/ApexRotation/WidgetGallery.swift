import SwiftUI
import WidgetKit

struct WidgetGallery: View {
    let config: RotationConfig?
    @State var scheme: ColorScheme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var palette: Palette { .forScheme(scheme) }

    var body: some View {
        VStack(spacing: 0) {
            SheetTitle(text: "桌面小组件")
                .overlay(alignment: .leading) {
                    ThemeButton { scheme = scheme == .dark ? .light : .dark }
                        .buttonStyle(CircleButtonStyle())
                        .padding(.top, 8)
                }
            TimelineView(.everyMinute) { context in
                let entry = config.map { RotationEntry(date: context.date, config: $0) }
                    ?? .sample(at: context.date)
                ScrollView(showsIndicators: false) {
                    LazyVStack(alignment: .leading, spacing: 14) {
                        section("小号", family: .systemSmall, entry: entry)
                        section("中号", family: .systemMedium, entry: entry)
                        section("大号", family: .systemLarge, entry: entry)
                    }
                    .padding(.bottom, 24)
                }
            }
        }
        .padding(.horizontal, 20)
        .foregroundStyle(palette.ink)
        .background(palette.page.ignoresSafeArea())
        .environment(\.colorScheme, scheme)
        .animation(reduceMotion ? nil : .easeInOut(duration: 0.35), value: scheme)
    }

    private func section(_ title: String, family: WidgetFamily, entry: RotationEntry) -> some View {
        let small = family == .systemSmall
        let columns = Array(repeating: GridItem(.flexible(), spacing: 14), count: small ? 2 : 1)
        return VStack(alignment: .leading, spacing: 10) {
            Text(title).font(.subheadline.weight(.semibold)).foregroundStyle(palette.secondary)
                .accessibilityAddTraits(.isHeader)
            LazyVGrid(columns: columns, spacing: 14) {
                ForEach(WidgetKind.allCases.filter { $0.family == family }, id: \.self) { kind in
                    Color.clear
                        .aspectRatio(small ? 1 : family == .systemMedium ? 2.14 : 0.955, contentMode: .fit)
                        .overlay { RotationWidgetView(kind: kind, entry: entry) }
                        .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
                        .shadow(color: .black.opacity(scheme == .dark ? 0.18 : 0.09), radius: 4, y: 2)
                        .accessibilityLabel(kind.name)
                }
            }
        }
        .padding(.top, 6)
    }
}
