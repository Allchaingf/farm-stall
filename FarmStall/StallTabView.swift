//
//  StallTabView.swift
//  Farm Stall
//
//  Tab 1 "Stall" — hub + screens 01 Setup, 02 Photo Markup, 09 Signage,
//  12 Material List, 14 Stall Detail, 15 Cycle Board, 17 Records Signoff.
//

import SwiftUI

// MARK: - Hub

struct StallTabView: View {
    @EnvironmentObject var store: DataStore

    var body: some View {
        NavigationView {
            Screen {
                ScreenHero(title: "Farm Stall", subtitle: "Stock the stall, count the box.",
                           icon: "storefront.fill")

                healthCard

                LazyVGrid(columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)], spacing: 12) {
                    StatTile(value: "\(store.products.count)", label: "Products", icon: "list.bullet", tint: Theme.primary)
                    StatTile(value: "\(store.lowStockProducts.count)", label: "Low / out", icon: "exclamationmark.triangle.fill", tint: Theme.warn)
                    StatTile(value: store.money(store.totalStockValue), label: "Stock value", icon: "shippingbox.fill", tint: Theme.fresh)
                    StatTile(value: store.money(store.totalSales), label: "Takings", icon: "banknote.fill", tint: Theme.price)
                }

                SectionHeader(title: "Your Stalls", icon: "storefront.fill")
                if store.stalls.isEmpty {
                    Card { EmptyStateView(icon: "storefront", title: "No stalls yet",
                                          message: "Set up your first stall to start tracking.") }
                } else {
                    ForEach(store.stalls) { stall in
                        NavigationLink(destination: StallDetailView(stallID: stall.id)) {
                            StallCard(stall: stall)
                        }.buttonStyle(.plain)
                    }
                }

                NavigationLink(destination: StallSetupView(existing: nil)) {
                    ActionLabel(title: "New Stall Setup", icon: "plus.circle.fill", kind: .primary)
                }

                SectionHeader(title: "Stall Tools", icon: "wrench.and.screwdriver.fill")
                VStack(spacing: 10) {
                    NavigationLink(destination: StallSetupView(existing: nil)) {
                        HubRow(number: "01", title: "Stall Setup", subtitle: "Set the stall type and location.",
                               icon: "signpost.right.fill", tint: Theme.primary)
                    }.buttonStyle(.plain)
                    NavigationLink(destination: StallMarkupView()) {
                        HubRow(number: "02", title: "Stall Photo Markup", subtitle: "Photo the stall, mark shelves & signage.",
                               icon: "photo.on.rectangle.angled", tint: Theme.action)
                    }.buttonStyle(.plain)
                    NavigationLink(destination: SignageDisplayView()) {
                        HubRow(number: "09", title: "Signage & Display", subtitle: "Price signs and presentation.",
                               icon: "tag.fill", tint: Theme.price)
                    }.buttonStyle(.plain)
                    NavigationLink(destination: MaterialListView()) {
                        HubRow(number: "12", title: "Material List", subtitle: "Full stall kit checklist.",
                               icon: "shippingbox.and.arrow.backward.fill", tint: Theme.fresh)
                    }.buttonStyle(.plain)
                    NavigationLink(destination: CycleBoardView()) {
                        HubRow(number: "15", title: "Cycle Board", subtitle: "Today's stock, restock & reconcile.",
                               icon: "calendar.day.timeline.left", tint: Theme.primary)
                    }.buttonStyle(.plain)
                    NavigationLink(destination: RecordsSignoffView()) {
                        HubRow(number: "17", title: "Records Signoff", subtitle: "Sign off the period result.",
                               icon: "signature", tint: Theme.action)
                    }.buttonStyle(.plain)
                }
            }
            .navigationTitle("Stall")
        }
        .navigationViewStyle(StackNavigationViewStyle())
    }

    private var healthCard: some View {
        Card {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Stall Health").font(FStallFont.headline(13)).foregroundColor(Theme.textSecondary)
                        Text("\(Int(store.stallHealth * 100))%")
                            .font(FStallFont.display(34)).foregroundColor(healthColor)
                    }
                    Spacer()
                    ZStack {
                        Circle().stroke(Theme.bgSecondary, lineWidth: 10).frame(width: 70, height: 70)
                        Circle().trim(from: 0, to: CGFloat(store.stallHealth))
                            .stroke(healthColor, style: StrokeStyle(lineWidth: 10, lineCap: .round))
                            .frame(width: 70, height: 70).rotationEffect(.degrees(-90))
                        Image(systemName: "leaf.fill").foregroundColor(healthColor)
                    }
                }
                ProgressView(value: store.stallHealth).accentColor(healthColor)
                if let last = store.lastReconciliation {
                    HStack(spacing: 6) {
                        Image(systemName: last.isShort ? "exclamationmark.triangle.fill" : "checkmark.seal.fill")
                            .foregroundColor(last.isShort ? Theme.danger : Theme.fresh).font(.system(size: 12))
                        Text(last.isShort ? "Last box short \(store.money(abs(last.difference)))" : "Last box reconciled OK")
                            .font(FStallFont.body(12)).foregroundColor(Theme.textSecondary)
                    }
                }
            }
        }
    }
    private var healthColor: Color {
        store.stallHealth > 0.7 ? Theme.fresh : (store.stallHealth > 0.4 ? Theme.warn : Theme.danger)
    }
}

// MARK: - Stall card

struct StallCard: View {
    let stall: Stall
    var body: some View {
        Card {
            HStack(spacing: 14) {
                ZStack {
                    RoundedRectangle(cornerRadius: 13).fill(stall.type == .honestyBox ? Theme.primary.opacity(0.15) : Theme.fresh.opacity(0.15))
                        .frame(width: 50, height: 50)
                    Image(systemName: stall.type.icon).font(.system(size: 20, weight: .bold))
                        .foregroundColor(stall.type == .honestyBox ? Theme.primary : Theme.fresh)
                }
                VStack(alignment: .leading, spacing: 3) {
                    Text(stall.title).font(FStallFont.headline(16)).foregroundColor(Theme.textPrimary)
                    Text(stall.location.isEmpty ? stall.type.rawValue : stall.location)
                        .font(FStallFont.body(12)).foregroundColor(Theme.textSecondary).lineLimit(1)
                }
                Spacer()
                StatusBadge(text: stall.status.rawValue, color: stall.status.color, icon: stall.status.icon)
            }
        }
    }
}

// MARK: - Stall picker bar (for tool screens)

struct StallPickerBar: View {
    @EnvironmentObject var store: DataStore
    @Binding var selected: UUID?
    var body: some View {
        if store.stalls.count > 1 {
            VStack(alignment: .leading, spacing: 6) {
                Text("STALL").font(FStallFont.headline(11)).foregroundColor(Theme.textMuted)
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(store.stalls) { s in
                            SelectableChip(title: s.title, isSelected: selected == s.id) { selected = s.id }
                        }
                    }
                }
            }
        }
    }
}

// MARK: - 01 Stall Setup

struct StallSetupView: View {
    @EnvironmentObject var store: DataStore
    @EnvironmentObject var toast: ToastCenter
    @Environment(\.presentationMode) private var presentation

    let existing: Stall?
    @State private var stall: Stall

    init(existing: Stall?) {
        self.existing = existing
        _stall = State(initialValue: existing ?? Stall(title: ""))
    }

    private var isNew: Bool { existing == nil }

    var body: some View {
        Screen {
            ScreenHero(title: "Stall Setup", subtitle: "Set the stall type and location.",
                       icon: "signpost.right.fill")

            FSTextField(title: "Stall", text: $stall.title, icon: "storefront.fill", placeholder: "Stall name")
            LabeledPicker(title: "Type", selection: $stall.type, options: StallType.allCases) { $0.rawValue }
            FSTextField(title: "Location", text: $stall.location, icon: "mappin.and.ellipse")

            Card {
                HStack {
                    Image(systemName: "list.bullet.rectangle.fill").foregroundColor(Theme.primary)
                    VStack(alignment: .leading, spacing: 1) {
                        Text("Products").font(FStallFont.headline(14)).foregroundColor(Theme.textPrimary)
                        Text("\(store.products.count) in your assortment").font(FStallFont.body(12)).foregroundColor(Theme.textSecondary)
                    }
                    Spacer()
                }
            }
            LabeledPicker(title: "Status", selection: $stall.status, options: StallStatus.allCases) { $0.rawValue }
            FSTextEditor(title: "Notes", text: $stall.notes)

            VStack(spacing: 10) {
                Button { save(lock: true) } label: { Text("Lock Stall") }.fsButton(.primary)
                HStack(spacing: 10) {
                    Button { save(lock: false) } label: { Text("Keep Setup") }.fsButton(.fresh)
                    Button { clear() } label: { Text("Clear Fields") }.fsButton(.secondary)
                }
                NavigationLink(destination: ProductListView()) {
                    ActionLabel(title: "Open Product List", icon: "list.bullet", kind: .action)
                }
            }
        }
        .navigationTitle(isNew ? "New Stall" : "Edit Stall")
    }

    private func save(lock: Bool) {
        guard !stall.title.trimmingCharacters(in: .whitespaces).isEmpty else {
            toast.show("Enter a stall name"); return
        }
        if lock { stall.status = .normal }
        if isNew { store.addStall(stall) } else { store.updateStall(stall) }
        toast.show(lock ? "Stall locked" : "Setup saved")
        if isNew && lock { presentation.wrappedValue.dismiss() }
    }
    private func clear() {
        stall.title = ""; stall.location = ""; stall.notes = ""
        toast.show("Fields cleared")
    }
}

// MARK: - 14 Stall Detail

struct StallDetailView: View {
    @EnvironmentObject var store: DataStore
    @EnvironmentObject var toast: ToastCenter
    let stallID: UUID

    private var stall: Stall? { store.stall(stallID) }

    var body: some View {
        Screen {
            if let stall = stall {
                ScreenHero(title: stall.title, subtitle: "Everything about this stall in one card.",
                           icon: stall.type.icon, tint: stall.status.color)

                if let data = stall.photoData, let ui = UIImage(data: data) {
                    Image(uiImage: ui).resizable().scaledToFill()
                        .frame(height: 170).frame(maxWidth: .infinity).clipped()
                        .clipShape(RoundedRectangle(cornerRadius: 16))
                }

                Card {
                    VStack(spacing: 10) {
                        InfoRow(label: "Type", value: stall.type.rawValue)
                        Divider().background(Theme.divider)
                        InfoRow(label: "Location", value: stall.location.isEmpty ? "—" : stall.location)
                        Divider().background(Theme.divider)
                        InfoRow(label: "Status", value: stall.status.rawValue, valueColor: stall.status.color)
                        Divider().background(Theme.divider)
                        InfoRow(label: "Priority", value: stall.priority.rawValue, valueColor: stall.priority.color)
                    }
                }

                LazyVGrid(columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)], spacing: 12) {
                    StatTile(value: "\(store.products.count)", label: "Products", icon: "list.bullet")
                    StatTile(value: store.money(store.totalStockValue), label: "Stock value", icon: "shippingbox.fill", tint: Theme.fresh)
                    StatTile(value: store.money(store.salesFor(stallID).reduce(0){$0+$1.takings}), label: "Takings", icon: "banknote.fill", tint: Theme.price)
                    StatTile(value: "\(stall.markups.count)", label: "Markups", icon: "mappin", tint: Theme.action)
                }

                if !stall.notes.isEmpty {
                    Card {
                        VStack(alignment: .leading, spacing: 6) {
                            Text("NOTES").font(FStallFont.headline(11)).foregroundColor(Theme.textMuted)
                            Text(stall.notes).font(FStallFont.body(14)).foregroundColor(Theme.textPrimary)
                        }
                    }
                }

                VStack(spacing: 10) {
                    NavigationLink(destination: StallSetupView(existing: stall)) {
                        ActionLabel(title: "Update Stall", icon: "pencil", kind: .primary)
                    }
                    HStack(spacing: 10) {
                        Button { store.duplicateStall(stall); toast.show("Stall duplicated") } label: {
                            Text("Duplicate Stall")
                        }.fsButton(.fresh)
                        Button { store.deleteStall(stall); toast.show("Stall deleted"); } label: {
                            Text("Delete")
                        }.fsButton(.danger)
                    }
                    NavigationLink(destination: StallMarkupView()) {
                        ActionLabel(title: "Open Markup", icon: "photo.on.rectangle.angled", kind: .action)
                    }
                    NavigationLink(destination: ReportsExportView()) {
                        ActionLabel(title: "Open Reports", icon: "chart.bar.doc.horizontal.fill")
                    }
                }
            } else {
                EmptyStateView(icon: "storefront", title: "Stall not found", message: "It may have been deleted.")
            }
        }
        .navigationTitle("Stall Detail")
    }
}
