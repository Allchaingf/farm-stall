//
//  OnboardingView.swift
//  Farm Stall
//
//  4-screen "stall-stock" onboarding. Each screen has a unique illustrated
//  scene and a unique interactive gesture (tap, drag, scroll-parallax,
//  long-press). Choices configure the app and seed the first stall.
//

import SwiftUI
import Combine

final class OnboardingModel: ObservableObject {
    @Published var stallType: StallType = .honestyBox
    @Published var frequency: UseFrequency = .daily
    @Published var groups: Set<String> = ["Eggs", "Veg/Herbs"]
    @Published var seasonal: Bool = true
    @Published var currency: String = "$"
    @Published var rounding: RoundingMode = .round
    @Published var draft: [Product] = []
    @Published var stallTitle: String = "Roadside Stall"
    @Published var priority: Priority = .normal
    @Published var startMode: String = "Create Now"

    let groupOptions = ["Eggs", "Veg/Herbs", "Honey/Preserves"]
    let currencies = ["$", "£", "€", "R", "A$"]

    func buildDraft() {
        var items: [Product] = []
        if groups.contains("Eggs") {
            items.append(Product(name: "Free-Range Eggs", category: .eggs, unit: .halfDozen,
                                 seasonal: false, price: 3.5, cost: 1.2, rounding: rounding,
                                 currentStock: 12, parLevel: 4))
        }
        if groups.contains("Veg/Herbs") {
            items.append(Product(name: "Garden Veg", category: .veg, unit: .each,
                                 seasonal: seasonal, price: 2.0, cost: 0.5, rounding: rounding,
                                 currentStock: 10, parLevel: 4))
            items.append(Product(name: "Fresh Herbs", category: .herbs, unit: .bunch,
                                 seasonal: seasonal, price: 2.0, cost: 0.3, rounding: rounding,
                                 currentStock: 6, parLevel: 3))
        }
        if groups.contains("Honey/Preserves") {
            items.append(Product(name: "Raw Honey", category: .honey, unit: .jar,
                                 seasonal: false, price: 8.0, cost: 3.0, rounding: .mixed,
                                 currentStock: 5, parLevel: 2))
            items.append(Product(name: "Preserves", category: .preserves, unit: .jar,
                                 seasonal: seasonal, price: 6.0, cost: 2.2, rounding: .mixed,
                                 currentStock: 4, parLevel: 2))
        }
        // keep previously edited values where names match
        draft = items.map { item in
            if let existing = draft.first(where: { $0.name == item.name }) {
                var merged = item
                merged.price = existing.price
                merged.currentStock = existing.currentStock
                merged.parLevel = existing.parLevel
                return merged
            }
            return item
        }
    }
}

struct OnboardingView: View {
    var onComplete: () -> Void
    @EnvironmentObject var store: DataStore

    @AppStorage("hasCompletedOnboarding") private var hasOnboarded = false
    @AppStorage("currency") private var currencyPref = "$"
    @AppStorage("defaultRounding") private var roundingPref = RoundingMode.round.rawValue
    @AppStorage("stallType") private var stallTypePref = StallType.honestyBox.rawValue

    @StateObject private var model = OnboardingModel()
    @State private var page = 0
    @State private var isVisible = true

    var body: some View {
        ZStack {
            ScreenBackground()

            VStack(spacing: 0) {
                // Pages
                TabView(selection: $page) {
                    O1EntryScreen(model: model, isVisible: $isVisible).tag(0)
                    O2ProductsScreen(model: model, isVisible: $isVisible).tag(1)
                    O3StockScreen(model: model, isVisible: $isVisible).tag(2)
                    O4FirstRecordScreen(model: model, isVisible: $isVisible).tag(3)
                }
                .tabViewStyle(PageTabViewStyle(indexDisplayMode: .never))
                .animation(.easeInOut, value: page)

                // Controls
                VStack(spacing: 16) {
                    // dots
                    HStack(spacing: 8) {
                        ForEach(0..<4) { i in
                            Capsule()
                                .fill(i == page ? Theme.primary : Theme.cardBorder)
                                .frame(width: i == page ? 24 : 8, height: 8)
                                .animation(.spring(response: 0.4, dampingFraction: 0.7), value: page)
                        }
                    }

                    HStack(spacing: 12) {
                        Button("Skip") { finish() }
                            .fsButton(.secondary, fullWidth: false)

                        Button(primaryLabel) {
                            if page < 3 {
                                if page == 1 { model.buildDraft() }
                                withAnimation(.spring(response: 0.45, dampingFraction: 0.8)) { page += 1 }
                            } else {
                                finish()
                            }
                        }
                        .fsButton(.primary)
                    }
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 18)
            }
        }
        .onAppear { isVisible = true; model.currency = currencyPref }
        .onDisappear { isVisible = false }
    }

    private var primaryLabel: String {
        switch page {
        case 0: return "Enter \(model.stallType.rawValue)"
        case 1: return "Set Products"
        case 2: return "Set Stock & Prices"
        default: return "Create Stall Record"
        }
    }

    private func finish() {
        // persist preferences
        currencyPref = model.currency
        roundingPref = model.rounding.rawValue
        stallTypePref = model.stallType.rawValue
        store.setCurrency(model.currency)

        if model.draft.isEmpty { model.buildDraft() }

        switch model.startMode {
        case "Use Sample":
            store.seedSample()
        case "Start Empty":
            break
        default: // Create Now
            for p in model.draft { store.addProduct(p) }
            var stall = Stall(title: model.stallTitle.isEmpty ? "Roadside Stall" : model.stallTitle,
                              type: model.stallType, location: "")
            stall.priority = model.priority
            stall.restockDays = model.frequency == .weekend ? [1, 7] : [2, 5]
            store.addStall(stall)
        }
        hasOnboarded = true
        onComplete()
    }
}

// MARK: - O1 Entry (tap-to-trigger)

private struct O1EntryScreen: View {
    @ObservedObject var model: OnboardingModel
    @Binding var isVisible: Bool
    @State private var burst = false
    @State private var shelfFill = false

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 22) {
                scene
                    .frame(height: 180)
                    .frame(maxWidth: .infinity)

                VStack(alignment: .leading, spacing: 6) {
                    Text("Farm Stall Entry").font(FStallFont.display(28)).foregroundColor(Theme.textPrimary)
                    Text("Turn farm surplus into a clear stall plan. No sign-up.")
                        .font(FStallFont.body(15)).foregroundColor(Theme.textSecondary)
                }

                Text("STALL TYPE  ·  tap to stock the shelf")
                    .font(FStallFont.headline(11)).foregroundColor(Theme.textMuted)
                VStack(spacing: 10) {
                    ForEach(StallType.allCases) { type in
                        typeCard(type)
                    }
                }

                LabeledPicker(title: "Use Frequency", selection: $model.frequency,
                              options: UseFrequency.allCases) { $0.rawValue }
                LabeledPicker(title: "Start Mode", selection: $model.startMode.asPicker,
                              options: ["Create Now", "Use Sample", "Start Empty"].map { PickerString(value: $0) }) { $0.value }
            }
            .padding(20)
        }
        .onDisappear { burst = false; shelfFill = false }
    }

    private var scene: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .fill(Theme.bgSecondary)
                .overlay(RoundedRectangle(cornerRadius: 24).stroke(Theme.cardBorder, lineWidth: 1))

            // shelf
            RoundedRectangle(cornerRadius: 5).fill(Color(hex: 0xB98C4F))
                .frame(width: 200, height: 12).offset(y: 40)

            HStack(spacing: 16) {
                ForEach(0..<4) { i in
                    Image(systemName: ["oval.fill", "leaf.fill", "carrot.fill", "drop.fill"][i])
                        .font(.system(size: 26, weight: .bold))
                        .foregroundColor([Color(hex: 0xFBE3B0), Theme.fresh, Theme.action, Theme.primary][i])
                        .offset(y: shelfFill ? 22 : 80)
                        .opacity(shelfFill ? 1 : 0)
                        .animation(.spring(response: 0.5, dampingFraction: 0.6).delay(Double(i) * 0.08), value: shelfFill)
                }
            }

            // burst particles
            ForEach(0..<8) { i in
                Circle().fill(Theme.primaryGlow)
                    .frame(width: 8, height: 8)
                    .offset(x: burst ? CGFloat(cos(Double(i) / 8 * 2 * .pi)) * 90 : 0,
                            y: burst ? CGFloat(sin(Double(i) / 8 * 2 * .pi)) * 60 - 8 : -8)
                    .opacity(burst ? 0 : 1)
            }
        }
    }

    private func typeCard(_ type: StallType) -> some View {
        let selected = model.stallType == type
        return Button {
            model.stallType = type
            burst = false; shelfFill = false
            withAnimation(.easeOut(duration: 0.5)) { burst = true }
            withAnimation { shelfFill = true }
        } label: {
            HStack(spacing: 12) {
                Image(systemName: type.icon).font(.system(size: 18, weight: .bold))
                    .foregroundColor(selected ? .white : Theme.primary)
                    .frame(width: 42, height: 42)
                    .background(RoundedRectangle(cornerRadius: 11).fill(selected ? Theme.primary : Theme.primary.opacity(0.12)))
                VStack(alignment: .leading, spacing: 2) {
                    Text(type.rawValue).font(FStallFont.headline(16)).foregroundColor(Theme.textPrimary)
                    Text(type.blurb).font(FStallFont.body(12)).foregroundColor(Theme.textSecondary)
                }
                Spacer()
                Image(systemName: selected ? "checkmark.circle.fill" : "circle")
                    .foregroundColor(selected ? Theme.fresh : Theme.cardBorder)
            }
            .padding(12)
            .background(RoundedRectangle(cornerRadius: 15).fill(Theme.card))
            .overlay(RoundedRectangle(cornerRadius: 15).stroke(selected ? Theme.primary : Theme.cardBorder, lineWidth: selected ? 2 : 1))
        }
        .buttonStyle(.plain)
    }
}

// MARK: - O2 Products (drag-to-shelf)

private struct O2ProductsScreen: View {
    @ObservedObject var model: OnboardingModel
    @Binding var isVisible: Bool
    @State private var dragOffset: CGSize = .zero
    @State private var draggingGroup: String? = nil
    @State private var placedFlash = false

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 20) {
                // Shelf drop zone
                ZStack {
                    RoundedRectangle(cornerRadius: 22).fill(Theme.bgSecondary)
                        .overlay(RoundedRectangle(cornerRadius: 22).stroke(placedFlash ? Theme.fresh : Theme.cardBorder, lineWidth: placedFlash ? 2 : 1))
                    VStack(spacing: 8) {
                        Image(systemName: "tray.full.fill").font(.system(size: 24)).foregroundColor(Theme.primary)
                        Text(model.groups.isEmpty ? "Drag products up onto the shelf" : "On the shelf")
                            .font(FStallFont.headline(13)).foregroundColor(Theme.textSecondary)
                        HStack(spacing: 14) {
                            ForEach(Array(model.groups).sorted(), id: \.self) { g in
                                Image(systemName: groupIcon(g)).font(.system(size: 22, weight: .bold))
                                    .foregroundColor(groupColor(g))
                                    .transition(.scale)
                            }
                        }
                    }.padding()
                }
                .frame(height: 130)

                VStack(alignment: .leading, spacing: 6) {
                    Text("Products").font(FStallFont.display(26)).foregroundColor(Theme.textPrimary)
                    Text("Add what you sell. Drag a tile up to stock it, or tap.")
                        .font(FStallFont.body(15)).foregroundColor(Theme.textSecondary)
                }

                // Draggable tiles
                HStack(spacing: 12) {
                    ForEach(model.groupOptions, id: \.self) { g in
                        productTile(g)
                    }
                }

                Toggle(isOn: $model.seasonal) {
                    Label("Mark veg / herbs as seasonal", systemImage: "sun.max.fill")
                        .font(FStallFont.headline(14)).foregroundColor(Theme.textPrimary)
                }
                .toggleStyle(SwitchToggleStyle(tint: Theme.fresh))
                .padding(14)
                .background(RoundedRectangle(cornerRadius: 14).fill(Theme.card))
                .overlay(RoundedRectangle(cornerRadius: 14).stroke(Theme.cardBorder, lineWidth: 1))

                VStack(alignment: .leading, spacing: 6) {
                    Text("CURRENCY").font(FStallFont.headline(11)).foregroundColor(Theme.textMuted)
                    HStack(spacing: 8) {
                        ForEach(model.currencies, id: \.self) { c in
                            SelectableChip(title: c, isSelected: model.currency == c, tint: Theme.fresh) {
                                model.currency = c
                            }
                        }
                    }
                }
            }
            .padding(20)
        }
    }

    private func productTile(_ g: String) -> some View {
        let selected = model.groups.contains(g)
        let isDragging = draggingGroup == g
        return VStack(spacing: 8) {
            Image(systemName: groupIcon(g)).font(.system(size: 26, weight: .bold))
                .foregroundColor(selected ? .white : groupColor(g))
            Text(g).font(FStallFont.headline(12)).foregroundColor(selected ? .white : Theme.textPrimary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity).frame(height: 92)
        .background(RoundedRectangle(cornerRadius: 16).fill(selected ? groupColor(g) : Theme.card))
        .overlay(RoundedRectangle(cornerRadius: 16).stroke(selected ? groupColor(g) : Theme.cardBorder, lineWidth: selected ? 2 : 1))
        .offset(isDragging ? dragOffset : .zero)
        .scaleEffect(isDragging ? 1.06 : 1)
        .zIndex(isDragging ? 1 : 0)
        .gesture(
            DragGesture()
                .onChanged { v in
                    draggingGroup = g
                    dragOffset = v.translation
                }
                .onEnded { v in
                    if v.translation.height < -40 {  // dragged up onto shelf
                        withAnimation(.spring(response: 0.4, dampingFraction: 0.7)) { _ = model.groups.insert(g) }
                        flash()
                    }
                    withAnimation(.spring(response: 0.4, dampingFraction: 0.7)) { dragOffset = .zero; draggingGroup = nil }
                }
        )
        .onTapGesture {
            withAnimation(.spring(response: 0.4, dampingFraction: 0.7)) {
                if selected { model.groups.remove(g) } else { model.groups.insert(g); flash() }
            }
        }
    }

    private func flash() {
        placedFlash = true
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) { withAnimation { placedFlash = false } }
    }

    private func groupIcon(_ g: String) -> String {
        switch g {
        case "Eggs": return "oval.portrait.fill"
        case "Veg/Herbs": return "leaf.fill"
        default: return "drop.fill"
        }
    }
    private func groupColor(_ g: String) -> Color {
        switch g {
        case "Eggs": return Theme.primary
        case "Veg/Herbs": return Theme.fresh
        default: return Theme.action
        }
    }
}

// MARK: - O3 Stock & Prices (scroll-parallax)

private struct O3StockScreen: View {
    @ObservedObject var model: OnboardingModel
    @Binding var isVisible: Bool
    @State private var scrollY: CGFloat = 0

    var body: some View {
        ScrollView(showsIndicators: false) {
            // scroll tracker
            GeometryReader { proxy -> Color in
                let y = proxy.frame(in: .named("o3scroll")).minY
                DispatchQueue.main.async { self.scrollY = y }
                return Color.clear
            }
            .frame(height: 0)

            VStack(alignment: .leading, spacing: 18) {
                // Parallax header scene — shelves shift with scroll
                ZStack {
                    RoundedRectangle(cornerRadius: 22).fill(Theme.bgSecondary)
                        .overlay(RoundedRectangle(cornerRadius: 22).stroke(Theme.cardBorder, lineWidth: 1))
                    HStack(spacing: 18) {
                        ForEach(0..<3) { i in
                            VStack(spacing: 4) {
                                Image(systemName: ["oval.fill", "carrot.fill", "drop.fill"][i])
                                    .font(.system(size: 22, weight: .bold))
                                    .foregroundColor([Theme.primary, Theme.fresh, Theme.action][i])
                                RoundedRectangle(cornerRadius: 3).fill(Color(hex: 0xB98C4F)).frame(width: 44, height: 6)
                            }
                            .offset(y: -scrollY * (0.15 + Double(i) * 0.06))
                        }
                    }
                    Image(systemName: "tag.fill").foregroundColor(Theme.price)
                        .offset(x: 70, y: -28 + scrollY * 0.1)
                }
                .frame(height: 120).clipped()

                VStack(alignment: .leading, spacing: 6) {
                    Text("Stock & Prices").font(FStallFont.display(26)).foregroundColor(Theme.textPrimary)
                    Text("Set stock levels and prices. Scroll to fill the shelves.")
                        .font(FStallFont.body(15)).foregroundColor(Theme.textSecondary)
                }

                VStack(alignment: .leading, spacing: 6) {
                    Text("DEFAULT PRICE VIEW").font(FStallFont.headline(11)).foregroundColor(Theme.textMuted)
                    HStack(spacing: 8) {
                        ForEach(RoundingMode.allCases) { m in
                            SelectableChip(title: m == .round ? "Round Prices" : m.rawValue,
                                           isSelected: model.rounding == m, tint: Theme.action) {
                                model.rounding = m
                                for i in model.draft.indices { model.draft[i].rounding = m }
                            }
                        }
                    }
                    Text(model.rounding.blurb).font(FStallFont.body(12)).foregroundColor(Theme.textSecondary)
                }

                if model.draft.isEmpty {
                    EmptyStateView(icon: "shippingbox", title: "No products yet",
                                   message: "Go back and add products to set stock & prices.")
                } else {
                    ForEach(model.draft.indices, id: \.self) { i in
                        draftRow(i)
                    }
                }
            }
            .padding(20)
        }
        .coordinateSpace(name: "o3scroll")
        .onAppear { if model.draft.isEmpty { model.buildDraft() } }
    }

    private func draftRow(_ i: Int) -> some View {
        let p = model.draft[i]
        return Card {
            VStack(alignment: .leading, spacing: 12) {
                HStack(spacing: 10) {
                    Image(systemName: p.category.icon).foregroundColor(p.category.tint)
                    Text(p.name).font(FStallFont.headline(15)).foregroundColor(Theme.textPrimary)
                    Spacer()
                    Text(Pricing.format(Pricing.apply(model.rounding, to: p.price), currency: model.currency))
                        .font(FStallFont.title(16)).foregroundColor(Theme.price)
                }
                HStack(spacing: 12) {
                    FSNumberField(title: "Price", value: $model.draft[i].price, prefix: model.currency)
                    FSNumberField(title: "Stock", value: $model.draft[i].currentStock, icon: "shippingbox.fill")
                    FSNumberField(title: "Par", value: $model.draft[i].parLevel, icon: "arrow.down.to.line")
                }
            }
        }
    }
}

// MARK: - O4 First Record (long-press to stamp)

private struct O4FirstRecordScreen: View {
    @ObservedObject var model: OnboardingModel
    @Binding var isVisible: Bool
    @State private var pressProgress: CGFloat = 0
    @State private var stamped = false

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 20) {
                ZStack {
                    RoundedRectangle(cornerRadius: 22).fill(Theme.bgSecondary)
                        .overlay(RoundedRectangle(cornerRadius: 22).stroke(Theme.cardBorder, lineWidth: 1))
                    VStack(spacing: 10) {
                        ZStack {
                            Circle().stroke(Theme.cardBorder, lineWidth: 6).frame(width: 84, height: 84)
                            Circle().trim(from: 0, to: pressProgress)
                                .stroke(Theme.fresh, style: StrokeStyle(lineWidth: 6, lineCap: .round))
                                .frame(width: 84, height: 84).rotationEffect(.degrees(-90))
                            Image(systemName: stamped ? "checkmark.seal.fill" : "hand.tap.fill")
                                .font(.system(size: 30, weight: .bold))
                                .foregroundColor(stamped ? Theme.fresh : Theme.primary)
                        }
                        Text(stamped ? "Stamped & ready" : "Press & hold to stamp the record")
                            .font(FStallFont.headline(12)).foregroundColor(Theme.textSecondary)
                    }
                }
                .frame(height: 170)
                .gesture(
                    LongPressGesture(minimumDuration: 0.9)
                        .onChanged { _ in
                            withAnimation(.linear(duration: 0.9)) { pressProgress = 1 }
                        }
                        .onEnded { _ in
                            withAnimation(.spring()) { stamped = true; pressProgress = 1 }
                        }
                )

                VStack(alignment: .leading, spacing: 6) {
                    Text("First Stall Record").font(FStallFont.display(26)).foregroundColor(Theme.textPrimary)
                    Text("Create one stall now, load a sample, or start empty.")
                        .font(FStallFont.body(15)).foregroundColor(Theme.textSecondary)
                }

                FSTextField(title: "Stall Title", text: $model.stallTitle, icon: "signpost.right.fill")

                LabeledPicker(title: "Priority", selection: $model.priority,
                              options: Priority.allCases) { $0.rawValue }

                VStack(alignment: .leading, spacing: 8) {
                    Text("START MODE").font(FStallFont.headline(11)).foregroundColor(Theme.textMuted)
                    ForEach(["Create Now", "Use Sample", "Start Empty"], id: \.self) { mode in
                        Button { model.startMode = mode } label: {
                            HStack {
                                Image(systemName: model.startMode == mode ? "largecircle.fill.circle" : "circle")
                                    .foregroundColor(model.startMode == mode ? Theme.fresh : Theme.cardBorder)
                                VStack(alignment: .leading, spacing: 1) {
                                    Text(mode).font(FStallFont.headline(15)).foregroundColor(Theme.textPrimary)
                                    Text(modeBlurb(mode)).font(FStallFont.body(12)).foregroundColor(Theme.textSecondary)
                                }
                                Spacer()
                            }
                            .padding(12)
                            .background(RoundedRectangle(cornerRadius: 13).fill(Theme.card))
                            .overlay(RoundedRectangle(cornerRadius: 13).stroke(model.startMode == mode ? Theme.fresh : Theme.cardBorder, lineWidth: model.startMode == mode ? 2 : 1))
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            .padding(20)
        }
        .onDisappear { pressProgress = 0; stamped = false }
    }

    private func modeBlurb(_ m: String) -> String {
        switch m {
        case "Use Sample": return "Load a demo stall with stock, prices & a reconciliation"
        case "Start Empty": return "Begin with a blank stall"
        default: return "Create your stall with the products you set"
        }
    }
}

// MARK: - String picker helpers

struct PickerString: Hashable, Identifiable {
    let value: String
    var id: String { value }
}

extension Binding where Value == String {
    /// Bridges a String binding to a PickerString binding for LabeledPicker.
    var asPicker: Binding<PickerString> {
        Binding<PickerString>(
            get: { PickerString(value: self.wrappedValue) },
            set: { self.wrappedValue = $0.value }
        )
    }
}
