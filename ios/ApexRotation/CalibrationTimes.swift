import SwiftUI
import UIKit

enum TimeField: String {
    case end = "本轮结束时间"
    case duration = "每张地图时长"

    var minuteStep: Int { self == .duration ? 5 : 1 }
    var hourCount: Int { self == .duration ? 13 : 24 }

    func minutes(hourRow: Int, minuteRow: Int) -> Int {
        let value = hourRow * 60 + minuteRow * minuteStep
        return self == .duration ? max(minuteStep, value) : value
    }

    func title(row: Int, column: Int) -> String {
        let value = column == 0 ? row : row * minuteStep
        if self == .end { return String(format: "%02d", value) + (column == 0 ? " 时" : " 分") }
        return "\(value)" + (column == 0 ? " 小时" : " 分")
    }
}

struct CalibrationTimes: View {
    @Binding var draft: CalibrationDraft
    @Binding var field: TimeField?
    @Environment(\.colorScheme) private var scheme

    private var endMinutes: Binding<Int> {
        Binding(get: {
            let calendar = Calendar.current
            return calendar.component(.hour, from: draft.end) * 60 + calendar.component(.minute, from: draft.end)
        }, set: { value in
            if let end = Calendar.current.date(bySettingHour: value / 60, minute: value % 60,
                                                second: 0, of: draft.end) {
                draft.end = end
            }
        })
    }

    var body: some View {
        VStack(spacing: 0) {
            row(.end, text: TimeFormat.clock.string(from: draft.end), minutes: endMinutes)
            row(.duration, text: TimeFormat.duration(seconds: draft.duration),
                minutes: Binding(get: { draft.duration / 60 }, set: { draft.duration = $0 * 60 }))
        }
    }

    private func row(_ item: TimeField, text: String, minutes: Binding<Int>) -> some View {
        let palette = Palette.forScheme(scheme)
        let expanded = field == item
        return VStack(spacing: 0) {
            Divider()
            Button {
                field = expanded ? nil : item
            } label: {
                HStack(spacing: 8) {
                    Text(item.rawValue).font(.body.weight(.medium))
                    Spacer(minLength: 0)
                    Text(text)
                        .font(.body.weight(.semibold)).monospacedDigit()
                        .lineLimit(1).minimumScaleFactor(0.75)
                        .padding(.horizontal, 11)
                        .frame(minHeight: 36)
                        .foregroundStyle(expanded ? palette.accent : palette.ink)
                        .background(expanded ? palette.accent.opacity(0.13) : palette.fill,
                                    in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                        .layoutPriority(1)
                }
                .padding(.vertical, 10)
                .frame(minHeight: 60)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            // 保持原生滚轮的尺寸和实例不变，只动画外层的可见高度。
            TimeWheel(field: item, minutes: minutes)
                .frame(maxWidth: .infinity)
                .frame(height: 180)
                .transaction { $0.animation = nil }
                .frame(height: expanded ? 180 : 0, alignment: .top)
                .clipped()
                .opacity(expanded ? 1 : 0)
                .allowsHitTesting(expanded)
                .accessibilityHidden(!expanded)
        }
    }
}

// 两列由同一个系统滚轮管理，共享选中栏与手势范围。
struct TimeWheel: UIViewRepresentable {
    let field: TimeField
    @Binding var minutes: Int

    func makeCoordinator() -> Coordinator { Coordinator(self) }

    func makeUIView(context: Context) -> UIPickerView {
        let wheel = UIPickerView()
        wheel.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        wheel.setContentCompressionResistancePriority(.defaultLow, for: .vertical)
        wheel.dataSource = context.coordinator
        wheel.delegate = context.coordinator
        return wheel
    }

    func updateUIView(_ wheel: UIPickerView, context: Context) {
        context.coordinator.source = self
        let style: UIUserInterfaceStyle = context.environment.colorScheme == .dark ? .dark : .light
        if wheel.overrideUserInterfaceStyle != style { wheel.overrideUserInterfaceStyle = style }
        guard context.coordinator.selection != minutes else { return }
        context.coordinator.selection = minutes
        let rows = [minutes / 60, minutes % 60 / field.minuteStep]
        for column in rows.indices where wheel.selectedRow(inComponent: column) != rows[column] {
            wheel.selectRow(rows[column], inComponent: column, animated: false)
        }
    }

    final class Coordinator: NSObject, UIPickerViewDataSource, UIPickerViewDelegate {
        var source: TimeWheel
        var selection: Int?

        init(_ source: TimeWheel) { self.source = source }

        func numberOfComponents(in pickerView: UIPickerView) -> Int { 2 }

        func pickerView(_ pickerView: UIPickerView, numberOfRowsInComponent component: Int) -> Int {
            component == 0 ? source.field.hourCount : 60 / source.field.minuteStep
        }

        func pickerView(_ pickerView: UIPickerView, widthForComponent component: Int) -> CGFloat { 106 }

        func pickerView(_ pickerView: UIPickerView, rowHeightForComponent component: Int) -> CGFloat { 38 }

        func pickerView(_ pickerView: UIPickerView, titleForRow row: Int, forComponent component: Int) -> String? {
            source.field.title(row: row, column: component)
        }

        func pickerView(_ pickerView: UIPickerView, didSelectRow row: Int, inComponent component: Int) {
            let hour = pickerView.selectedRow(inComponent: 0)
            let minute = pickerView.selectedRow(inComponent: 1)
            let value = source.field.minutes(hourRow: hour, minuteRow: minute)
            if source.field == .duration && hour == 0 && minute == 0 {
                pickerView.selectRow(1, inComponent: 1, animated: true)
            }
            selection = value
            source.minutes = value
        }
    }
}
