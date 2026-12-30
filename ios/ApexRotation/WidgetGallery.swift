import SwiftUI

struct WidgetGallery: View {
    let config: RotationConfig?
    @Environment(\.colorScheme) private var scheme
    private var palette: Palette { .forScheme(scheme) }

    var body: some View {
        VStack(spacing: 0) {
            SheetTitle(text: "桌面小组件")
            TimelineView(.everyMinute) { context in
                let entry = config.map { RotationEntry(date: context.date, config: $0) }
                    ?? .sample(at: context.date)
                ScrollView(showsIndicators: false) {
                    LazyVStack(alignment: .leading, spacing: 14) {
                        Text("中号").font(.subheadline).foregroundStyle(palette.secondary)
                        preview(.mediumSplit, entry, height: 160)
                        preview(.mediumDual, entry, height: 160)
                        Text("小号").font(.subheadline).foregroundStyle(palette.secondary)
                        LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                            preview(.smallCurrent, entry, height: 152)
                            preview(.smallNext, entry, height: 152)
                            preview(.smallCountdown, entry, height: 152)
                        }
                        Text("大号").font(.subheadline).foregroundStyle(palette.secondary)
                        preview(.largeList, entry, height: 350)
                        preview(.largeOverlay, entry, height: 350)
                    }
                    .padding(.vertical, 12)
                }
            }
        }
        .padding(.horizontal, 22)
        .background(palette.panel.ignoresSafeArea())
    }

    private func preview(_ kind: WidgetKind, _ entry: RotationEntry, height: CGFloat) -> some View {
        RotationWidgetView(kind: kind, entry: entry)
            .frame(maxWidth: .infinity)
            .frame(height: height)
            .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 22, style: .continuous).stroke(palette.rule, lineWidth: 0.5))
            .accessibilityLabel(kind.name)
    }
}
