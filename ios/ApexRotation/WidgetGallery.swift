import SwiftUI
import WidgetKit

struct WidgetGallery: View {
    let config: RotationConfig?
    @Binding var theme: ThemeMode
    let systemScheme: ColorScheme
    @Environment(\.colorScheme) private var pageScheme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var palette: Palette { .forScheme(pageScheme) }
    private var widgetScheme: ColorScheme { theme.colorScheme ?? systemScheme }

    var body: some View {
        VStack(spacing: 0) {
            SheetTitle(text: "桌面小组件")
                .overlay(alignment: .leading) {
                    ThemeButton(scheme: widgetScheme) {
                        theme = widgetScheme == .dark ? .light : .dark
                    }
                    .buttonStyle(CircleButtonStyle())
                    .accessibilityLabel(widgetScheme == .dark ? "小组件切换到浅色" : "小组件切换到深色")
                    .padding(.top, 8)
                }
                .padding(.horizontal, 20)
            TimelineView(.everyMinute) { context in
                let entry = config.map { RotationEntry(date: context.date, config: $0) }
                    ?? .sample(at: context.date)
                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 14) {
                        section("小号", family: .systemSmall, entry: entry)
                        section("中号", family: .systemMedium, entry: entry)
                        section("大号", family: .systemLarge, entry: entry)
                    }
                    .padding(.horizontal, 20)
                    .padding(.bottom, 24)
                }
            }
        }
        .foregroundStyle(palette.ink)
        .background(palette.page.ignoresSafeArea())
    }

    private func section(_ title: String, family: WidgetFamily, entry: RotationEntry) -> some View {
        let kinds = WidgetKind.allCases.filter { $0.family == family }
        return VStack(alignment: .leading, spacing: 10) {
            Text(title).font(.subheadline.weight(.semibold)).foregroundStyle(palette.secondary)
                .accessibilityAddTraits(.isHeader)
            if family == .systemSmall {
                HStack(spacing: 14) {
                    ForEach(kinds, id: \.self) { preview($0, entry: entry, ratio: 1) }
                }
            } else {
                ForEach(kinds, id: \.self) {
                    preview($0, entry: entry, ratio: family == .systemMedium ? 2.14 : 0.955)
                }
            }
        }
        .padding(.top, 6)
    }

    private func preview(_ kind: WidgetKind, entry: RotationEntry, ratio: CGFloat) -> some View {
        let outline = RoundedRectangle(cornerRadius: 22, style: .continuous)
        return Color.clear
            .aspectRatio(ratio, contentMode: .fit)
            .overlay {
                RotationWidgetView(kind: kind, entry: entry)
                    .environment(\.colorScheme, widgetScheme)
                    .id(entry.current.start)
                    .transition(.opacity)
            }
            .animation(reduceMotion ? nil : .easeInOut(duration: 0.32), value: widgetScheme)
            .animation(reduceMotion ? nil : .easeInOut(duration: 0.35), value: entry.current.start)
            .clipShape(outline)
            .overlay(outline.strokeBorder(palette.rule, lineWidth: 0.5))
            .shadow(color: .black.opacity(pageScheme == .dark ? 0.14 : 0.07), radius: 4, y: 2)
            .accessibilityLabel(kind.name)
    }
}
