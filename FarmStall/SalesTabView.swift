//
//  SalesTabView.swift
//  Farm Stall
//
//  Tab 4 "Sales" — hub + 08 Sales Log, 07 Honesty Box & Cash.
//

import SwiftUI

// MARK: - Hub

struct SalesTabView: View {
    @EnvironmentObject var store: DataStore
    @State private var showSaleEditor = false

    var body: some View {
        NavigationView {
            Screen {
                ScreenHero(title: "Sales", subtitle: "Log takings and reconcile the box.",
                           icon: "banknote.fill")

                LazyVGrid(columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)], spacing: 12) {
                    StatTile(value: store.money(store.totalSales), label: "Total takings", icon: "banknote.fill", tint: Theme.fresh)
                    StatTile(value: "\(store.sales.count)", label: "Sales logged", icon: "doc.text.fill", tint: Theme.primary)
                    StatTile(value: store.money(abs(store.totalShortfall)), label: "Total shortfall", icon: "exclamationmark.triangle.fill", tint: Theme.danger)
                    StatTile(value: "\(store.reconciliations.count)", label: "Reconciles", icon: "checkmark.circle.fill", tint: Theme.action)
                }

                Button { showSaleEditor = true } label: { Label("Log Sales", systemImage: "plus.circle.fill") }.fsButton(.primary)

                VStack(spacing: 10) {
                    NavigationLink(destination: SalesLogView()) {
                        HubRow(number: "08", title: "Sales Log", subtitle: "Log items sold and takings.", icon: "doc.text.fill", tint: Theme.primary)
                    }.buttonStyle(.plain)
                    NavigationLink(destination: HonestyBoxView()) {
                        HubRow(number: "07", title: "Honesty Box & Cash", subtitle: "Reconcile expected vs actual cash.", icon: "shippingbox.fill", tint: Theme.fresh, hot: true)
                    }.buttonStyle(.plain)
                }

                if !store.salesByProduct().isEmpty {
                    SectionHeader(title: "Top Sellers", icon: "chart.bar.fill")
                    ForEach(Array(store.salesByProduct().prefix(5)), id: \.product.id) { item in
                        topSellerRow(item)
                    }
                }
            }
            .navigationTitle("Sales")
            .sheet(isPresented: $showSaleEditor) {
                SaleEditorView(stallID: store.stalls.first?.id)
            }
        }
        .navigationViewStyle(StackNavigationViewStyle())
    }

    private func topSellerRow(_ item: (product: Product, qty: Double, takings: Double)) -> some View {
        let max = store.salesByProduct().first?.takings ?? 1
        return Card {
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Image(systemName: item.product.category.icon).foregroundColor(item.product.category.tint)
                    Text(item.product.name).font(FStallFont.headline(14)).foregroundColor(Theme.textPrimary)
                    Spacer()
                    Text(store.money(item.takings)).font(FStallFont.title(15)).foregroundColor(Theme.fresh)
                }
                GeometryReader { g in
                    ZStack(alignment: .leading) {
                        Capsule().fill(Theme.bgSecondary).frame(height: 7)
                        Capsule().fill(Theme.freshGradient).frame(width: g.size.width * CGFloat(item.takings / Swift.max(max, 0.01)), height: 7)
                    }
                }.frame(height: 7)
                Text("\(trimmedNum(item.qty)) sold").font(FStallFont.body(11)).foregroundColor(Theme.textSecondary)
            }
        }
    }
}

// MARK: - 08 Sales Log

struct SalesLogView: View {
    @EnvironmentObject var store: DataStore
    @EnvironmentObject var toast: ToastCenter
    @State private var showEditor = false

    var body: some View {
        Screen {
            ScreenHero(title: "Sales Log", subtitle: "Log items sold and takings.",
                       icon: "doc.text.fill", tint: Theme.primary)

            Button { showEditor = true } label: { Label("Log Sales", systemImage: "plus.circle.fill") }.fsButton(.primary)

            if store.sales.isEmpty {
                Card { EmptyStateView(icon: "doc.text", title: "No sales yet", message: "Log your first sale to track takings.") }
            } else {
                ForEach(store.sales) { sale in saleCard(sale) }
            }

            NavigationLink(destination: SignageDisplayView()) {
                ActionLabel(title: "Open Signage & Display", icon: "tag.fill", kind: .action)
            }
        }
        .navigationTitle("Sales Log")
        .sheet(isPresented: $showEditor) { SaleEditorView(stallID: store.stalls.first?.id) }
    }

    private func saleCard(_ sale: SaleEntry) -> some View {
        Card {
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(dateStr(sale.date)).font(FStallFont.headline(14)).foregroundColor(Theme.textPrimary)
                        Text("\(trimmedNum(sale.itemCount)) items").font(FStallFont.body(12)).foregroundColor(Theme.textSecondary)
                    }
                    Spacer()
                    Text(store.money(sale.takings)).font(FStallFont.title(18)).foregroundColor(Theme.fresh)
                    Button { store.deleteSale(sale); toast.show("Sale removed") } label: {
                        Image(systemName: "trash").foregroundColor(Theme.danger)
                    }.padding(.leading, 6)
                }
                Divider().background(Theme.divider)
                ForEach(sale.lines) { line in
                    HStack {
                        Text(store.product(line.productID)?.name ?? "Item").font(FStallFont.body(13)).foregroundColor(Theme.textSecondary)
                        Spacer()
                        Text("\(trimmedNum(line.qty)) × \(store.money(line.unitPrice))").font(FStallFont.mono(12)).foregroundColor(Theme.textSecondary)
                        Text(store.money(line.lineTotal)).font(FStallFont.headline(13)).foregroundColor(Theme.textPrimary).frame(width: 60, alignment: .trailing)
                    }
                }
                if !sale.note.isEmpty {
                    Text(sale.note).font(FStallFont.body(12)).foregroundColor(Theme.textMuted).italic()
                }
            }
        }
    }
}

// MARK: - 07 Honesty Box & Cash

struct HonestyBoxView: View {
    @EnvironmentObject var store: DataStore
    @EnvironmentObject var toast: ToastCenter
    @State private var selectedID: UUID?
    @State private var expected: Double = 0
    @State private var actual: Double = 0
    @State private var notes = ""

    private var difference: Double { actual - expected }

    var body: some View {
        Screen {
            ScreenHero(title: "Honesty Box & Cash", subtitle: "Reconcile expected vs actual cash.",
                       icon: "shippingbox.fill", tint: Theme.fresh)

            if !store.stalls.isEmpty { StallPickerBar(selected: $selectedID) }

            // Reconcile summary card
            Card {
                VStack(spacing: 12) {
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Difference").font(FStallFont.body(12)).foregroundColor(Theme.textSecondary)
                            Text(signed(difference)).font(FStallFont.display(30)).foregroundColor(diffColor)
                        }
                        Spacer()
                        Image(systemName: difference < -0.005 ? "exclamationmark.triangle.fill" : (difference > 0.005 ? "arrow.up.circle.fill" : "checkmark.seal.fill"))
                            .font(.system(size: 34)).foregroundColor(diffColor)
                    }
                    HStack {
                        miniStat("Expected", store.money(expected), Theme.primary)
                        miniStat("Actual", store.money(actual), Theme.fresh)
                    }
                    Text(diffMessage).font(FStallFont.body(12)).foregroundColor(diffColor)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
            }

            HStack(spacing: 10) {
                Button { expected = todaysSalesTotal() } label: {
                    Label("From sales", systemImage: "doc.text.fill").font(FStallFont.headline(12))
                }.fsButton(.secondary)
                Button { expected = store.expectedFromStock() } label: {
                    Label("From stock", systemImage: "shippingbox.fill").font(FStallFont.headline(12))
                }.fsButton(.secondary)
            }

            HStack(spacing: 12) {
                FSNumberField(title: "Expected Takings", value: $expected, prefix: store.currency)
                FSNumberField(title: "Actual Cash", value: $actual, prefix: store.currency)
            }
            FSTextEditor(title: "Notes", text: $notes, minHeight: 70)

            VStack(spacing: 10) {
                Button { reconcile() } label: { Text("Reconcile") }.fsButton(.primary)
                HStack(spacing: 10) {
                    Button { reconcile() } label: { Text("Keep Reconcile") }.fsButton(.fresh)
                    Button { clear() } label: { Text("Clear Fields") }.fsButton(.secondary)
                }
                NavigationLink(destination: SalesLogView()) {
                    ActionLabel(title: "Open Sales Log", icon: "doc.text.fill", kind: .action)
                }
            }

            Text("Card payments are never stored — cash reconciliation only.")
                .font(FStallFont.body(11)).foregroundColor(Theme.textMuted)
                .frame(maxWidth: .infinity, alignment: .center)

            if !store.reconciliations.isEmpty {
                SectionHeader(title: "Past Reconciliations", icon: "clock.arrow.circlepath")
                ForEach(store.reconciliations.prefix(8)) { r in recRow(r) }
            }
        }
        .navigationTitle("Honesty Box")
        .onAppear {
            if selectedID == nil { selectedID = store.stalls.first?.id }
            if expected == 0 { expected = todaysSalesTotal() }
        }
    }

    private func miniStat(_ label: String, _ value: String, _ color: Color) -> some View {
        VStack(spacing: 2) {
            Text(label).font(FStallFont.body(11)).foregroundColor(Theme.textSecondary)
            Text(value).font(FStallFont.title(18)).foregroundColor(color)
        }.frame(maxWidth: .infinity)
        .padding(.vertical, 10)
        .background(RoundedRectangle(cornerRadius: 12).fill(Theme.bgSecondary))
    }
    private func recRow(_ r: Reconciliation) -> some View {
        Card {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(dateStr(r.date)).font(FStallFont.headline(14)).foregroundColor(Theme.textPrimary)
                    Text("Exp \(store.money(r.expected)) · Act \(store.money(r.actual))")
                        .font(FStallFont.body(12)).foregroundColor(Theme.textSecondary)
                }
                Spacer()
                Text(signed(r.difference)).font(FStallFont.title(16))
                    .foregroundColor(r.isShort ? Theme.danger : (r.isOver ? Theme.warn : Theme.fresh))
                Button { store.deleteReconciliation(r) } label: { Image(systemName: "trash").foregroundColor(Theme.danger) }.padding(.leading, 6)
            }
        }
    }

    private var diffColor: Color { difference < -0.005 ? Theme.danger : (difference > 0.005 ? Theme.warn : Theme.fresh) }
    private var diffMessage: String {
        if difference < -0.005 { return "Box is short — possible shrinkage or missed sale." }
        if difference > 0.005 { return "Box is over — extra cash or undercounted sales." }
        return "Box balances. Honesty box is on track." }
    private func signed(_ v: Double) -> String { (v >= 0 ? "+" : "-") + store.money(abs(v)) }
    private func todaysSalesTotal() -> Double {
        let cal = Calendar.current
        return store.sales.filter { cal.isDateInToday($0.date) }.reduce(0) { $0 + $1.takings }
    }
    private func reconcile() {
        store.addReconciliation(Reconciliation(stallID: selectedID, date: Date(), expected: expected, actual: actual, notes: notes))
        toast.show(difference < -0.005 ? "Logged — box short" : "Reconciled")
        notes = ""
    }
    private func clear() { expected = 0; actual = 0; notes = ""; toast.show("Cleared") }
}
