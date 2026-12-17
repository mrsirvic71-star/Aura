import AirliftFFI
import Combine
import Compression
import PhotosUI
import SwiftUI
import UIKit
import UniformTypeIdentifiers

struct PhoneHardwareMockupView: View {
    let isGlowing: Bool
    var body: some View {
        ZStack {
            Capsule().fill(Color.secondary.opacity(0.4)).frame(width: 5, height: 28).offset(x: -54, y: -40)
            Capsule().fill(isGlowing ? Color.orange : Color.secondary.opacity(0.4)).frame(width: 5, height: 28).offset(x: -54, y: -4).shadow(color: isGlowing ? Color.orange.opacity(0.9) : .clear, radius: isGlowing ? 7 : 0)
            Capsule().fill(isGlowing ? Color.orange : Color.secondary.opacity(0.4)).frame(width: 5, height: 44).offset(x: 54, y: -24).shadow(color: isGlowing ? Color.orange.opacity(0.9) : .clear, radius: isGlowing ? 7 : 0)
            RoundedRectangle(cornerRadius: 20, style: .continuous).stroke(Color.primary.opacity(0.35), lineWidth: 3).frame(width: 105, height: 195).background(RoundedRectangle(cornerRadius: 20).fill(Color(.secondarySystemBackground)))
            Capsule().fill(Color.primary.opacity(0.8)).frame(width: 28, height: 7).offset(y: -82)
        }
    }
}

struct PowerDownMenuMockupView: View {
    let isArrowBouncing: Bool
    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 20, style: .continuous).stroke(Color.primary.opacity(0.35), lineWidth: 3).frame(width: 105, height: 195).background(RoundedRectangle(cornerRadius: 20).fill(Color.black.opacity(0.9)))
            Capsule().fill(Color.white.opacity(0.4)).frame(width: 28, height: 7).offset(y: -82)
            VStack(spacing: 6) { Capsule().fill(Color.gray.opacity(0.4)).frame(width: 72, height: 16); Capsule().fill(Color.red.opacity(0.6)).frame(width: 72, height: 16) }.offset(y: -24)
            VStack { Spacer(); Circle().fill(Color.white.opacity(0.25)).frame(width: 32, height: 32).overlay(Image(systemName: "xmark").font(.system(size: 13, weight: .bold)).foregroundColor(.white)).padding(.bottom, 12) }.frame(height: 195)
            Image(systemName: "arrow.down").font(.system(size: 15, weight: .black)).foregroundColor(.yellow).shadow(color: .yellow.opacity(0.8), radius: 4).offset(y: isArrowBouncing ? 46 : 32)
        }
    }
}

struct ResolutionInputField: View {
    let title: String
    @Binding var value: Int
    let range: ClosedRange<Int>
    let pillBackground: Color
    let accentColor: Color
    let onChange: (Int) -> Void
    let onTapStep: () -> Void

    @State private var text: String = ""
    @FocusState private var isFocused: Bool

    private var clampedValue: Int {
        min(max(value, range.lowerBound), range.upperBound)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(L(title))
                .font(.caption.weight(.semibold))
                .foregroundStyle(.secondary)
                .lineLimit(1)

            HStack(spacing: 2) {
                Button {
                    onTapStep()
                    apply(clampedValue - 1)
                } label: {
                    Image(systemName: "minus")
                        .font(.system(size: 11, weight: .bold))
                        .frame(width: 28, height: 32)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .disabled(clampedValue <= range.lowerBound)
                .opacity(clampedValue <= range.lowerBound ? 0.35 : 1.0)
                .accessibilityLabel(Text("−"))

                HStack(spacing: 3) {
                    TextField("", text: $text)
                        .font(.subheadline.weight(.semibold))
                        .monospacedDigit()
                        .multilineTextAlignment(.center)
                        .keyboardType(.numberPad)
                        .focused($isFocused)
                        .submitLabel(.done)
                        .onSubmitCompat { commitEdit() }
                        .accessibilityLabel(Text(L(title)))
                        .compatibleOnChange(of: text) { _, newValue in
                            let digits = newValue.filter(\.isNumber)
                            if digits != newValue {
                                text = digits
                                return
                            }
                            guard let parsed = Int(digits) else { return }
                            if range.contains(parsed), parsed != value {
                                value = parsed
                                onChange(parsed)
                            }
                        }
                    Text("px")
                        .font(.caption2.weight(.medium))
                        .foregroundStyle(.secondary)
                }
                .padding(.horizontal, 6)
                .frame(height: 32)
                .background(pillBackground, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .stroke(isFocused ? accentColor : Color.clear, lineWidth: 1.5)
                )

                Button {
                    onTapStep()
                    apply(clampedValue + 1)
                } label: {
                    Image(systemName: "plus")
                        .font(.system(size: 11, weight: .bold))
                        .frame(width: 28, height: 32)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .disabled(clampedValue >= range.upperBound)
                .opacity(clampedValue >= range.upperBound ? 0.35 : 1.0)
                .accessibilityLabel(Text("+"))
            }
        }
        .onAppear {
            text = "\(clampedValue)"
        }
        .compatibleOnChange(of: value) { _, newValue in
            let clamped = min(max(newValue, range.lowerBound), range.upperBound)
            if !isFocused || Int(text) != clamped {
                text = "\(clamped)"
            }
        }
        .compatibleOnChange(of: isFocused) { _, focused in
            if !focused {
                commitEdit()
            }
        }
    }

    private func apply(_ newValue: Int) {
        let clamped = min(max(newValue, range.lowerBound), range.upperBound)
        text = "\(clamped)"
        if clamped != value {
            value = clamped
        }
        onChange(clamped)
    }

    private func commitEdit() {
        let digits = text.filter(\.isNumber)
        let parsed = Int(digits) ?? clampedValue
        let clamped = min(max(parsed, range.lowerBound), range.upperBound)
        if text != "\(clamped)" {
            text = "\(clamped)"
        }
        if clamped != value {
            value = clamped
        }
        onChange(clamped)
    }
}

struct PixelStepperControl: View {
    let title: String
    var titleColor: Color = .secondary
    let value: Int
    let range: ClosedRange<Int>
    let pillBackground: Color
    let accentColor: Color
    let onChange: (Int) -> Void
    let onTapStep: () -> Void

    @State var isEditingNumber: Bool = false
    @State var textInput: String = ""
    @FocusState private var isFieldFocused: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(L(title))
                .font(.caption.weight(.semibold))
                .foregroundStyle(titleColor)
                .lineLimit(1)

            HStack(spacing: 4) {
                Button {
                    let next = max(range.lowerBound, value - 1)
                    onTapStep()
                    onChange(next)
                } label: {
                    Image(systemName: "minus")
                        .font(.system(size: 11, weight: .bold))
                        .frame(width: 24, height: 28)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .disabled(value <= range.lowerBound)
                .opacity(value <= range.lowerBound ? 0.35 : 1.0)

                if isEditingNumber {
                    TextField("0", text: $textInput)
                        .font(.caption.weight(.semibold))
                        .monospacedDigit()
                        .multilineTextAlignment(.center)
                        .keyboardType(.numbersAndPunctuation)
                        .frame(minWidth: 28, maxWidth: .infinity)
                        .focused($isFieldFocused)
                        .onSubmitCompat { commitEdit() }
                        .compatibleOnChange(of: textInput) { _, newValue in
                            let digits = newValue.filter(\.isNumber)
                            let cleaned = newValue.hasPrefix("-") ? "-" + digits : digits
                            if cleaned != newValue {
                                textInput = cleaned
                            }
                        }
                    if #unavailable(iOS 15.0) {

                        Button { commitEdit() } label: {
                            Image(systemName: "checkmark.circle.fill")
                                .font(.system(size: 15))
                        }
                        .buttonStyle(.plain)
                    }
                } else {
                    Text("\(value)")
                        .font(.caption.weight(.semibold))
                        .monospacedDigit()
                        .lineLimit(1)
                        .minimumScaleFactor(0.75)
                        .frame(minWidth: 28, maxWidth: .infinity, minHeight: 28)
                        .contentShape(Rectangle())
                        .onTapGesture {
                            textInput = "\(value)"
                            isEditingNumber = true
                            DispatchQueue.main.async { isFieldFocused = true }
                        }
                }

                Button {
                    let next = min(range.upperBound, value + 1)
                    onTapStep()
                    onChange(next)
                } label: {
                    Image(systemName: "plus")
                        .font(.system(size: 11, weight: .bold))
                        .frame(width: 24, height: 28)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .disabled(value >= range.upperBound)
                .opacity(value >= range.upperBound ? 0.35 : 1.0)
            }
            .padding(.horizontal, 4)
            .background(pillBackground, in: RoundedRectangle(cornerRadius: 9, style: .continuous))
        }
        .compatibleOnChange(of: isFieldFocused) { _, focused in
            if !focused && isEditingNumber {
                commitEdit()
            }
        }
    }

    func commitEdit() {
        isEditingNumber = false
        isFieldFocused = false
        let trimmed = textInput.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let parsed = Int(trimmed) else { return }
        let clamped = max(range.lowerBound, min(range.upperBound, parsed))
        if clamped != value {
            onChange(clamped)
        }
    }
}
