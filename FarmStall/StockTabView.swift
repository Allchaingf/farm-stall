//
//  StockTabView.swift
//  Farm Stall
//
//  Tab 3 "Stock" — hub + 05 Stock Levels, 06 Restock Schedule,
//  11 Spoilage & Waste.
//

import SwiftUI

// MARK: - Hub

struct StockTabView: View {
    @EnvironmentObject var store: DataStore
    var body: some View {
        NavigationView {
            Screen {
                ScreenHero(title: "Stock", subtitle: "Track stock, restock days and waste.",
                           icon: "shippingbox.fill")

                LazyVGrid(columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)], spacing: 12) {
                    StatTile(value: "\(store.lowStockProducts.count)", label: "Low stock", icon: "exclamationmark.triangle.fill", tint: Theme.warn)
                    StatTile(value: "\(store.outOfStockProducts.count)", label: "Out of stock", icon: "xmark.octagon.fill", tint: Theme.danger)
                    StatTile(value: trimmedNum(store.totalWasteUnits), label: "Waste units", icon: "trash.fill", tint: Theme.price)
                    StatTile(value: store.money(store.totalStockValue), label: "Stock value", icon: "shippingbox.fill", tint: Theme.fresh)
                }

                if !store.lowStockProducts.isEmpty {
                    Card {
                        VStack(alignment: .leading, spacing: 10) {
                            Label("Time to restock", systemImage: "tray.and.arrow.down.fill")
                                .font(FStallFont.headline(14)).foregroundColor(Theme.warn)
                            ForEach(store.lowStockProducts.prefix(5)) { p in
                                HStack {
                                    Image(systemName: p.category.icon).foregroundColor(p.category.tint).frame(width: 22)
                                    Text(p.name).font(FStallFont.body(14)).foregroundColor(Theme.textPrimary)
                                    Spacer()
                                    Text("\(trimmedNum(p.currentStock)) / \(trimmedNum(p.parLevel)) par")
                                        .font(FStallFont.mono(12)).foregroundColor(Theme.textSecondary)
                                }
                            }
                        }
                    }
                }

                VStack(spacing: 10) {
                    NavigationLink(destination: StockLevelsView()) {
                        HubRow(number: "05", title: "Stock Levels", subtitle: "Track stock and low alerts.", icon: "shippingbox.fill", tint: Theme.primary, hot: true)
                    }.buttonStyle(.plain)
                    NavigationLink(destination: RestockScheduleView()) {
                        HubRow(number: "06", title: "Restock Schedule", subtitle: "Plan restock days and freshness.", icon: "calendar.badge.clock", tint: Theme.fresh, hot: true)
                    }.buttonStyle(.plain)
                    NavigationLink(destination: SpoilageView()) {
                        HubRow(number: "11", title: "Spoilage & Waste", subtitle: "Manage unsold and spoiled stock.", icon: "trash.fill", tint: Theme.price)
                    }.buttonStyle(.plain)
                }
            }
            .navigationTitle("Stock")
        }
        .navigationViewStyle(StackNavigationViewStyle())
    }
}

// MARK: - 05 Stock Levels

struct StockLevelsView: View {
    @EnvironmentObject var store: DataStore
    @EnvironmentObject var toast: ToastCenter
    @State private var drafts: [Product] = []

    var body: some View {
        Screen {
            ScreenHero(title: "Stock Levels", subtitle: "Track stock and low alerts.",
                       icon: "shippingbox.fill", tint: Theme.primary)

            if drafts.isEmpty {
                Card { EmptyStateView(icon: "shippingbox", title: "No products", message: "Add products to track stock.") }
            } else {
                ForEach(drafts.indices, id: \.self) { i in stockRow(i) }
                VStack(spacing: 10) {
                    Button { saveAll() } label: { Text("Update Stock") }.fsButton(.primary)
                    HStack(spacing: 10) {
                        Button { saveAll() } label: { Text("Keep Stock") }.fsButton(.fresh)
                        Button { reload(); toast.show("Reset") } label: { Text("Clear Fields") }.fsButton(.secondary)
                    }
                    NavigationLink(destination: RestockScheduleView()) {
                        ActionLabel(title: "Open Restock Schedule", icon: "calendar.badge.clock", kind: .action)
                    }
                }
            }
        }
        .navigationTitle("Stock Levels")
        .onAppear(perform: reload)
    }

    private func stockRow(_ i: Int) -> some View {
        let p = drafts[i]
        let low = p.lowAlert && p.currentStock <= p.parLevel
        return Card {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Image(systemName: p.category.icon).foregroundColor(p.category.tint)
                    Text(p.name).font(FStallFont.headline(15)).foregroundColor(Theme.textPrimary)
                    Spacer()
                    if low { StatusBadge(text: p.currentStock <= 0 ? "Out" : "Low", color: Theme.warn, icon: "exclamationmark.triangle.fill") }
                    else { StatusBadge(text: "OK", color: Theme.fresh, icon: "checkmark") }
                }
                HStack(spacing: 12) {
                    Button { drafts[i].currentStock = max(0, drafts[i].currentStock - 1) } label: {
                        Image(systemName: "minus").font(.system(size: 16, weight: .bold)).foregroundColor(.white)
                            .frame(width: 40, height: 40).background(Circle().fill(Theme.price))
                    }
                    VStack(spacing: 0) {
                        Text(trimmedNum(drafts[i].currentStock)).font(FStallFont.display(26)).foregroundColor(Theme.textPrimary)
                        Text("in stock").font(FStallFont.body(11)).foregroundColor(Theme.textSecondary)
                    }.frame(maxWidth: .infinity)
                    Button { drafts[i].currentStock += 1 } label: {
                        Image(systemName: "plus").font(.system(size: 16, weight: .bold)).foregroundColor(.white)
                            .frame(width: 40, height: 40).background(Circle().fill(Theme.fresh))
                    }
                }
                HStack(spacing: 12) {
                    FSNumberField(title: "Current Stock", value: $drafts[i].currentStock, icon: "shippingbox.fill")
                    FSNumberField(title: "Par Level", value: $drafts[i].parLevel, icon: "arrow.down.to.line")
                }
                Toggle(isOn: $drafts[i].lowAlert) {
                    Label("Low alert", systemImage: "bell.fill").font(FStallFont.headline(13)).foregroundColor(Theme.textPrimary)
                }.toggleStyle(SwitchToggleStyle(tint: Theme.warn))
            }
        }
    }
    private func reload() { drafts = store.products }
    private func saveAll() {
        for var p in drafts { p.updated = Date(); store.updateProduct(p) }
        toast.show("Stock updated")
    }
}

// MARK: - 06 Restock Schedule

struct RestockScheduleView: View {
    @EnvironmentObject var store: DataStore
    @EnvironmentObject var toast: ToastCenter
    @State private var selectedID: UUID?
    @State private var stall = Stall(title: "")

    private let dayLetters = ["S", "M", "T", "W", "T", "F", "S"]

    var body: some View {
        Screen {
            ScreenHero(title: "Restock Schedule", subtitle: "Plan restock days and freshness.",
                       icon: "calendar.badge.clock", tint: Theme.fresh)
            if store.stalls.isEmpty {
                Card {
                    VStack(spacing: 14) {
                        EmptyStateView(icon: "calendar", title: "No stall yet", message: "Create a stall to plan restocks.")
                        NavigationLink(destination: StallSetupView(existing: nil)) {
                            ActionLabel(title: "New Stall Setup", icon: "plus.circle.fill", kind: .primary)
                        }
                    }
                }
            } else {
                StallPickerBar(selected: $selectedID)
                VStack(alignment: .leading, spacing: 8) {
                    Text("RESTOCK DAYS").font(FStallFont.headline(11)).foregroundColor(Theme.textMuted)
                    HStack(spacing: 8) {
                        ForEach(1...7, id: \.self) { d in
                            let on = stall.restockDays.contains(d)
                            Button {
                                if on { stall.restockDays.remove(d) } else { stall.restockDays.insert(d) }
                            } label: {
                                Text(dayLetters[d-1]).font(FStallFont.headline(15))
                                    .foregroundColor(on ? .white : Theme.textSecondary)
                                    .frame(width: 38, height: 38)
                                    .background(Circle().fill(on ? Theme.fresh : Theme.bgSecondary))
                                    .overlay(Circle().stroke(on ? Theme.fresh : Theme.cardBorder, lineWidth: 1))
                            }
                        }
                    }
                }
                FSTextEditor(title: "Bring List", text: $stall.bringList, minHeight: 70)
                FSTextField(title: "Freshness", text: $stall.freshness, icon: "leaf.fill")
                FSTextField(title: "Rotation", text: $stall.rotation, icon: "arrow.triangle.2.circlepath")

                VStack(spacing: 10) {
                    Button { save("Restock set") } label: { Text("Set Restock") }.fsButton(.primary)
                    HStack(spacing: 10) {
                        Button { save("Restock saved") } label: { Text("Keep Restock") }.fsButton(.fresh)
                        Button { clear() } label: { Text("Clear Fields") }.fsButton(.secondary)
                    }
                    NavigationLink(destination: HonestyBoxView()) {
                        ActionLabel(title: "Open Honesty Box & Cash", icon: "banknote.fill", kind: .action)
                    }
                }
            }
        }
        .navigationTitle("Restock Schedule")
        .onAppear(perform: reload)
        .onChange(of: selectedID) { _ in reload() }
    }
    private func reload() {
        if selectedID == nil { selectedID = store.stalls.first?.id }
        stall = store.stall(selectedID) ?? store.stalls.first ?? Stall(title: "")
    }
    private func save(_ m: String) { store.updateStall(stall); toast.show(m) }
    private func clear() { stall.restockDays = []; stall.bringList = ""; stall.freshness = ""; toast.show("Cleared") }
}

// MARK: - 11 Spoilage & Waste

struct SpoilageView: View {
    @EnvironmentObject var store: DataStore
    @EnvironmentObject var toast: ToastCenter
    @State private var selectedID: UUID?
    @State private var productID: UUID?
    @State private var unsold: Double = 0
    @State private var spoiled: Double = 0
    @State private var markdown: Double = 0
    @State private var compost = false
    @State private var note = ""

    var body: some View {
        Screen {
            ScreenHero(title: "Spoilage & Waste", subtitle: "Manage unsold and spoiled stock.",
                       icon: "trash.fill", tint: Theme.price)

            if !store.stalls.isEmpty { StallPickerBar(selected: $selectedID) }

            VStack(alignment: .leading, spacing: 6) {
                Text("PRODUCT").font(FStallFont.headline(11)).foregroundColor(Theme.textMuted)
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        SelectableChip(title: "General", isSelected: productID == nil) { productID = nil }
                        ForEach(store.products) { p in
                            SelectableChip(title: p.name, icon: p.category.icon, isSelected: productID == p.id, tint: p.category.tint) { productID = p.id }
                        }
                    }
                }
            }

            HStack(spacing: 12) {
                FSNumberField(title: "Unsold", value: $unsold, icon: "shippingbox.fill")
                FSNumberField(title: "Spoiled", value: $spoiled, icon: "trash.fill")
            }
            FSNumberField(title: "Markdown price", value: $markdown, prefix: store.currency)
            Toggle(isOn: $compost) {
                Label("Composted", systemImage: "leaf.arrow.triangle.circlepath").font(FStallFont.headline(14)).foregroundColor(Theme.textPrimary)
            }.toggleStyle(SwitchToggleStyle(tint: Theme.fresh))
                .padding(14).background(RoundedRectangle(cornerRadius: 14).fill(Theme.card))
                .overlay(RoundedRectangle(cornerRadius: 14).stroke(Theme.cardBorder, lineWidth: 1))
            FSTextField(title: "Note", text: $note, icon: "note.text")

            VStack(spacing: 10) {
                Button { log() } label: { Text("Log Waste") }.fsButton(.primary)
                HStack(spacing: 10) {
                    Button { log() } label: { Text("Keep Waste") }.fsButton(.fresh)
                    Button { clear() } label: { Text("Clear Fields") }.fsButton(.secondary)
                }
                NavigationLink(destination: MaterialListView()) {
                    ActionLabel(title: "Open Material List", icon: "shippingbox.and.arrow.backward.fill", kind: .action)
                }
            }

            if !store.wastes.isEmpty {
                SectionHeader(title: "Waste Log", icon: "clock.arrow.circlepath")
                Card {
                    HStack {
                        Text("Total waste value").font(FStallFont.body(13)).foregroundColor(Theme.textSecondary)
                        Spacer()
                        Text(store.money(store.wasteTotalValue())).font(FStallFont.title(18)).foregroundColor(Theme.price)
                    }
                }
                ForEach(store.wastes.prefix(8)) { w in wasteRow(w) }
            }
        }
        .navigationTitle("Spoilage & Waste")
        .onAppear { if selectedID == nil { selectedID = store.stalls.first?.id } }
    }
    private func wasteRow(_ w: WasteEntry) -> some View {
        Card {
            HStack {
                Image(systemName: w.compost ? "leaf.arrow.triangle.circlepath" : "trash.fill")
                    .foregroundColor(w.compost ? Theme.fresh : Theme.price)
                VStack(alignment: .leading, spacing: 2) {
                    Text(store.product(w.productID)?.name ?? "General").font(FStallFont.headline(14)).foregroundColor(Theme.textPrimary)
                    Text("\(trimmedNum(w.unsold)) unsold · \(trimmedNum(w.spoiled)) spoiled · \(dateStr(w.date))")
                        .font(FStallFont.body(11)).foregroundColor(Theme.textSecondary)
                }
                Spacer()
                Button { store.deleteWaste(w) } label: { Image(systemName: "xmark.circle.fill").foregroundColor(Theme.textMuted) }
            }
        }
    }
    private func log() {
        guard unsold > 0 || spoiled > 0 else { toast.show("Enter unsold or spoiled"); return }
        store.addWaste(WasteEntry(stallID: selectedID, productID: productID, date: Date(),
                                  unsold: unsold, spoiled: spoiled, markdown: markdown, compost: compost, note: note))
        toast.show("Waste logged"); clear()
    }
    private func clear() { unsold = 0; spoiled = 0; markdown = 0; compost = false; note = "" }
}
