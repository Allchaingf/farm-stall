//
//  Components.swift
//  Farm Stall
//
//  Shared UI building blocks: backgrounds, cards, custom button styles,
//  labelled fields, chips, stat tiles, badges, empty states and a toast.
//

import SwiftUI
import Combine

// MARK: - Keyboard helper

func hideKeyboard() {
    UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder),
                                    to: nil, from: nil, for: nil)
}

extension Color {
    init(hexString: String) {
        var s = hexString.trimmingCharacters(in: .whitespaces)
        if s.hasPrefix("#") { s.removeFirst() }
        let v = UInt(s, radix: 16) ?? 0xE0982A
        self.init(hex: v)
    }
}

// MARK: - Screen background

struct ScreenBackground: View {
    var body: some View {
        ZStack {
            Theme.bg.ignoresSafeArea()
            // soft amber glow top-right
            Circle()
                .fill(Theme.amberGlow)
                .frame(width: 320, height: 320)
                .blur(radius: 90)
                .offset(x: 140, y: -260)
            Circle()
                .fill(Theme.greenGlow)
                .frame(width: 280, height: 280)
                .blur(radius: 90)
                .offset(x: -150, y: 320)
        }
    }
}

// MARK: - Card

struct Card<Content: View>: View {
    var padding: CGFloat = 16
    @ViewBuilder var content: () -> Content
    var body: some View {
        content()
            .padding(padding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .fill(Theme.card)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .stroke(Theme.cardBorder, lineWidth: 1)
            )
            .shadow(color: Theme.shadow, radius: 10, x: 0, y: 6)
    }
}

// MARK: - Button styles

struct FSButtonStyle: ButtonStyle {
    enum Kind { case primary, action, fresh, price, danger, secondary }
    let kind: Kind
    var fullWidth: Bool = true

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(FStallFont.headline(16))
            .foregroundColor(fg)
            .padding(.vertical, 14)
            .padding(.horizontal, 18)
            .frame(maxWidth: fullWidth ? .infinity : nil)
            .background(bg)
            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            .overlay(border)
            .shadow(color: glow, radius: configuration.isPressed ? 2 : 9, x: 0, y: 5)
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .animation(.spring(response: 0.3, dampingFraction: 0.6), value: configuration.isPressed)
    }

    private var fg: Color {
        switch kind {
        case .primary:  return Theme.onPrimary
        case .action:   return Theme.onAction
        case .fresh, .price, .danger: return .white
        case .secondary: return Theme.textPrimary
        }
    }
    @ViewBuilder private var bg: some View {
        switch kind {
        case .primary:  Theme.primaryGradient
        case .action:   Theme.actionGradient
        case .fresh:    Theme.freshGradient
        case .price:    Theme.priceGradient
        case .danger:   LinearGradient(colors: [Theme.danger, Color(hex: 0xC53A3F)], startPoint: .top, endPoint: .bottom)
        case .secondary: Theme.card
        }
    }
    @ViewBuilder private var border: some View {
        if kind == .secondary {
            RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(Theme.cardBorder, lineWidth: 1.5)
        }
    }
    private var glow: Color {
        switch kind {
        case .primary: return Theme.amberGlow
        case .fresh:   return Theme.greenGlow
        case .secondary: return .clear
        default: return Theme.shadow
        }
    }
}

extension View {
    func fsButton(_ kind: FSButtonStyle.Kind, fullWidth: Bool = true) -> some View {
        buttonStyle(FSButtonStyle(kind: kind, fullWidth: fullWidth))
    }
}

// MARK: - Labelled text field

struct FSTextField: View {
    let title: String
    @Binding var text: String
    var icon: String? = nil
    var placeholder: String = ""

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title.uppercased())
                .font(FStallFont.headline(11))
                .foregroundColor(Theme.textMuted)
            HStack(spacing: 10) {
                if let icon = icon {
                    Image(systemName: icon).foregroundColor(Theme.primary).frame(width: 18)
                }
                TextField(placeholder.isEmpty ? title : placeholder, text: $text)
                    .font(FStallFont.body(16))
                    .foregroundColor(Theme.textPrimary)
            }
            .padding(.vertical, 12).padding(.horizontal, 14)
            .background(Theme.bgSecondary)
            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).stroke(Theme.cardBorder, lineWidth: 1))
        }
    }
}

// MARK: - Number / currency field

struct FSNumberField: View {
    let title: String
    @Binding var value: Double
    var icon: String? = nil
    var prefix: String? = nil
    @State private var text: String = ""

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title.uppercased())
                .font(FStallFont.headline(11))
                .foregroundColor(Theme.textMuted)
            HStack(spacing: 8) {
                if let icon = icon {
                    Image(systemName: icon).foregroundColor(Theme.primary).frame(width: 18)
                }
                if let prefix = prefix {
                    Text(prefix).font(FStallFont.headline(16)).foregroundColor(Theme.textSecondary)
                }
                TextField("0", text: Binding(
                    get: { text },
                    set: { newVal in
                        let cleaned = newVal.replacingOccurrences(of: ",", with: ".")
                        text = newVal
                        value = Double(cleaned) ?? 0
                    }))
                    .keyboardType(.decimalPad)
                    .font(FStallFont.body(16))
                    .foregroundColor(Theme.textPrimary)
            }
            .padding(.vertical, 12).padding(.horizontal, 14)
            .background(Theme.bgSecondary)
            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).stroke(Theme.cardBorder, lineWidth: 1))
        }
        .onAppear { syncText() }
    }

    private func syncText() {
        if value == 0 { text = "" }
        else if value == value.rounded() { text = String(Int(value)) }
        else { text = String(format: "%.2f", value) }
    }
}

// MARK: - Multiline editor with placeholder

struct FSTextEditor: View {
    let title: String
    @Binding var text: String
    var minHeight: CGFloat = 90

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title.uppercased())
                .font(FStallFont.headline(11))
                .foregroundColor(Theme.textMuted)
            ZStack(alignment: .topLeading) {
                if text.isEmpty {
                    Text("Type here…")
                        .font(FStallFont.body(15))
                        .foregroundColor(Theme.textMuted)
                        .padding(.top, 14).padding(.leading, 14)
                }
                TextEditor(text: $text)
                    .font(FStallFont.body(15))
                    .foregroundColor(Theme.textPrimary)
                    .frame(minHeight: minHeight)
                    .padding(8)
                    .background(Color.clear)
            }
            .background(Theme.bgSecondary)
            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).stroke(Theme.cardBorder, lineWidth: 1))
        }
    }
}

// MARK: - Section header

struct SectionHeader: View {
    let title: String
    var icon: String? = nil
    var accent: Color = Theme.primary
    var body: some View {
        HStack(spacing: 8) {
            if let icon = icon {
                Image(systemName: icon).font(.system(size: 14, weight: .bold)).foregroundColor(accent)
            }
            Text(title).font(FStallFont.title(18)).foregroundColor(Theme.textPrimary)
            Spacer()
        }
    }
}

// MARK: - Stat tile

struct StatTile: View {
    let value: String
    let label: String
    var icon: String
    var tint: Color = Theme.primary
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Image(systemName: icon)
                .font(.system(size: 16, weight: .bold))
                .foregroundColor(tint)
                .frame(width: 34, height: 34)
                .background(tint.opacity(0.15))
                .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
            Text(value).font(FStallFont.title(22)).foregroundColor(Theme.textPrimary)
                .minimumScaleFactor(0.6).lineLimit(1)
            Text(label).font(FStallFont.body(12)).foregroundColor(Theme.textSecondary)
                .lineLimit(2).fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
        .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(Theme.card))
        .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).stroke(Theme.cardBorder, lineWidth: 1))
    }
}

// MARK: - Selectable chip

struct SelectableChip: View {
    let title: String
    var icon: String? = nil
    let isSelected: Bool
    var tint: Color = Theme.primary
    let action: () -> Void
    var body: some View {
        Button(action: { withAnimation(.spring(response: 0.35, dampingFraction: 0.7)) { action() } }) {
            HStack(spacing: 6) {
                if let icon = icon { Image(systemName: icon).font(.system(size: 12, weight: .bold)) }
                Text(title).font(FStallFont.headline(14))
            }
            .foregroundColor(isSelected ? .white : Theme.textSecondary)
            .padding(.vertical, 9).padding(.horizontal, 14)
            .background(
                Capsule().fill(isSelected ? tint : Theme.bgSecondary)
            )
            .overlay(Capsule().stroke(isSelected ? tint : Theme.cardBorder, lineWidth: 1.2))
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Status badge

struct StatusBadge: View {
    let text: String
    var color: Color
    var icon: String? = nil
    var body: some View {
        HStack(spacing: 4) {
            if let icon = icon { Image(systemName: icon).font(.system(size: 10, weight: .bold)) }
            Text(text).font(FStallFont.headline(11))
        }
        .foregroundColor(color)
        .padding(.vertical, 5).padding(.horizontal, 10)
        .background(Capsule().fill(color.opacity(0.16)))
    }
}

// MARK: - Empty state

struct EmptyStateView: View {
    let icon: String
    let title: String
    let message: String
    var body: some View {
        VStack(spacing: 12) {
            Image(systemName: icon)
                .font(.system(size: 40, weight: .semibold))
                .foregroundColor(Theme.primary)
                .padding(22)
                .background(Circle().fill(Theme.primary.opacity(0.12)))
            Text(title).font(FStallFont.title(18)).foregroundColor(Theme.textPrimary)
            Text(message).font(FStallFont.body(14)).foregroundColor(Theme.textSecondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 30)
    }
}

// MARK: - Screen hero header

struct ScreenHero: View {
    let title: String
    let subtitle: String
    let icon: String
    var tint: Color = Theme.primary
    var body: some View {
        HStack(spacing: 14) {
            Image(systemName: icon)
                .font(.system(size: 22, weight: .bold))
                .foregroundColor(.white)
                .frame(width: 52, height: 52)
                .background(RoundedRectangle(cornerRadius: 15, style: .continuous).fill(tint))
                .shadow(color: tint.opacity(0.4), radius: 8, y: 4)
            VStack(alignment: .leading, spacing: 3) {
                Text(title).font(FStallFont.title(22)).foregroundColor(Theme.textPrimary)
                Text(subtitle).font(FStallFont.body(13)).foregroundColor(Theme.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer()
        }
    }
}

// MARK: - Toast

final class ToastCenter: ObservableObject {
    @Published var message: String? = nil
    private var work: DispatchWorkItem?
    func show(_ text: String) {
        message = text
        work?.cancel()
        let w = DispatchWorkItem { [weak self] in
            withAnimation { self?.message = nil }
        }
        work = w
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.8, execute: w)
    }
}

struct ToastOverlay: View {
    @ObservedObject var center: ToastCenter
    var body: some View {
        VStack {
            Spacer()
            if let msg = center.message {
                HStack(spacing: 8) {
                    Image(systemName: "checkmark.circle.fill").foregroundColor(Theme.fresh)
                    Text(msg).font(FStallFont.headline(14)).foregroundColor(.white)
                }
                .padding(.vertical, 12).padding(.horizontal, 18)
                .background(Capsule().fill(Color(hex: 0x2A2114)))
                .shadow(color: .black.opacity(0.25), radius: 10, y: 5)
                .padding(.bottom, 90)
                .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
        .animation(.spring(response: 0.4, dampingFraction: 0.8), value: center.message)
        .allowsHitTesting(false)
    }
}

// MARK: - Picker row (segmented-ish)

struct LabeledPicker<T: Hashable & Identifiable>: View {
    let title: String
    @Binding var selection: T
    let options: [T]
    let label: (T) -> String
    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title.uppercased()).font(FStallFont.headline(11)).foregroundColor(Theme.textMuted)
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(options) { opt in
                        SelectableChip(title: label(opt), isSelected: selection == opt) {
                            selection = opt
                        }
                    }
                }
            }
        }
    }
}

// MARK: - Info row

struct InfoRow: View {
    let label: String
    let value: String
    var valueColor: Color = Theme.textPrimary
    var body: some View {
        HStack {
            Text(label).font(FStallFont.body(14)).foregroundColor(Theme.textSecondary)
            Spacer()
            Text(value).font(FStallFont.headline(14)).foregroundColor(valueColor)
                .multilineTextAlignment(.trailing)
        }
    }
}

// MARK: - Action label (for NavigationLinks styled like buttons)

struct ActionLabel: View {
    let title: String
    var icon: String = "chevron.right"
    var kind: FSButtonStyle.Kind = .secondary
    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: icon).font(.system(size: 14, weight: .bold))
            Text(title).font(FStallFont.headline(16))
            Spacer()
            Image(systemName: "arrow.right").font(.system(size: 12, weight: .bold)).opacity(0.6)
        }
        .foregroundColor(fg)
        .padding(.vertical, 14).padding(.horizontal, 18)
        .frame(maxWidth: .infinity)
        .background(bg)
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay(border)
    }
    private var fg: Color {
        switch kind {
        case .primary: return Theme.onPrimary
        case .action: return Theme.onAction
        case .fresh, .price, .danger: return .white
        case .secondary: return Theme.textPrimary
        }
    }
    @ViewBuilder private var bg: some View {
        switch kind {
        case .primary: Theme.primaryGradient
        case .action: Theme.actionGradient
        case .fresh: Theme.freshGradient
        case .price: Theme.priceGradient
        case .danger: LinearGradient(colors: [Theme.danger, Color(hex: 0xC53A3F)], startPoint: .top, endPoint: .bottom)
        case .secondary: Theme.card
        }
    }
    @ViewBuilder private var border: some View {
        if kind == .secondary {
            RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(Theme.cardBorder, lineWidth: 1.5)
        }
    }
}

// MARK: - Navigation hub row

struct HubRow: View {
    let number: String
    let title: String
    let subtitle: String
    let icon: String
    var tint: Color = Theme.primary
    var hot: Bool = false
    var body: some View {
        HStack(spacing: 14) {
            ZStack {
                RoundedRectangle(cornerRadius: 13, style: .continuous)
                    .fill(tint.opacity(0.15))
                    .frame(width: 46, height: 46)
                Image(systemName: icon).font(.system(size: 18, weight: .bold)).foregroundColor(tint)
            }
            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 6) {
                    Text(title).font(FStallFont.headline(16)).foregroundColor(Theme.textPrimary)
                    if hot {
                        Text("KEY").font(FStallFont.headline(9)).foregroundColor(.white)
                            .padding(.horizontal, 5).padding(.vertical, 2)
                            .background(Capsule().fill(Theme.action))
                    }
                }
                Text(subtitle).font(FStallFont.body(12)).foregroundColor(Theme.textSecondary)
                    .lineLimit(2).fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 4)
            Image(systemName: "chevron.right").font(.system(size: 13, weight: .bold)).foregroundColor(Theme.textMuted)
        }
        .padding(14)
        .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(Theme.card))
        .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).stroke(Theme.cardBorder, lineWidth: 1))
    }
}
