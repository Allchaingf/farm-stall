//
//  ProductsTabView.swift
//  Farm Stall
//
//  Tab 2 "Products" — hub + 03 Product List, 04 Pricing,
//  10 Seasonal Availability, 13 Cost & Margin.
//

import SwiftUI

// MARK: - Hub

struct ProductsTabView: View {
    @EnvironmentObject var store: DataStore
    var body: some View {
        NavigationView {
            Screen {
                ScreenHero(title: "Products", subtitle: "List, price and season your assortment.",
                           icon: "list.bullet.rectangle.fill")

                LazyVGrid(columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)], spacing: 12) {
                    StatTile(value: "\(store.products.count)", label: "Products", icon: "list.bullet")
                    StatTile(value: "\(store.seasonalActive.count)", label: "In season", icon: "sun.max.fill", tint: Theme.fresh)
                    StatTile(value: store.money(store.totalStockValue), label: "Stock value", icon: "shippingbox.fill", tint: Theme.action)
                    StatTile(value: avgMargin, label: "Avg margin", icon: "percent", tint: Theme.price)
                }

                VStack(spacing: 10) {
                    NavigationLink(destination: ProductListView()) {
                        HubRow(number: "03", title: "Product List", subtitle: "List your products.", icon: "list.bullet.rectangle.fill", tint: Theme.primary, hot: true)
                    }.buttonStyle(.plain)
                    NavigationLink(destination: PricingView()) {
                        HubRow(number: "04", title: "Pricing", subtitle: "Price products for the honesty box.", icon: "tag.fill", tint: Theme.price, hot: true)
                    }.buttonStyle(.plain)
                    NavigationLink(destination: SeasonalView()) {
                        HubRow(number: "10", title: "Seasonal Availability", subtitle: "Track what's in season.", icon: "sun.max.fill", tint: Theme.fresh)
                    }.buttonStyle(.plain)
                    NavigationLink(destination: CostMarginView()) {
                        HubRow(number: "13", title: "Cost & Margin", subtitle: "Track cost vs price and margin.", icon: "percent", tint: Theme.action)
                    }.buttonStyle(.plain)
                }
            }
            .navigationTitle("Products")
        }
        .navigationViewStyle(StackNavigationViewStyle())
    }
    private var avgMargin: String {
        let priced = store.products.filter { $0.price > 0 }
        guard !priced.isEmpty else { return "—" }
        let avg = priced.reduce(0) { $0 + $1.marginPct } / Double(priced.count)
        return "\(Int(avg))%"
    }
}

// MARK: - 03 Product List

struct ProductListView: View {
    @EnvironmentObject var store: DataStore
    @EnvironmentObject var toast: ToastCenter
    @State private var editing: Product? = nil
    @State private var showEditor = false
    @State private var isNew = false
    @State private var filter: ProductCategory? = nil

    private var filtered: [Product] {
        guard let f = filter else { return store.products }
        return store.products.filter { $0.category == f }
    }

    var body: some View {
        Screen {
            ScreenHero(title: "Product List", subtitle: "List your products.",
                       icon: "list.bullet.rectangle.fill", tint: Theme.primary)

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    SelectableChip(title: "All", isSelected: filter == nil) { filter = nil }
                    ForEach(ProductCategory.allCases) { c in
                        SelectableChip(title: c.rawValue, icon: c.icon, isSelected: filter == c, tint: c.tint) {
                            filter = (filter == c ? nil : c)
                        }
                    }
                }
            }

            Button { addNew() } label: { Label("Add Product", systemImage: "plus.circle.fill") }.fsButton(.primary)

            if filtered.isEmpty {
                Card { EmptyStateView(icon: "shippingbox", title: "No products", message: "Add what you sell to start.") }
            } else {
                ForEach(filtered) { p in
                    Button { edit(p) } label: { ProductRow(product: p) }.buttonStyle(.plain)
                }
            }

            NavigationLink(destination: PricingView()) {
                ActionLabel(title: "Open Pricing", icon: "tag.fill", kind: .action)
            }
        }
        .navigationTitle("Product List")
        .sheet(isPresented: $showEditor) {
            if let p = editing { ProductEditorView(product: p, isNew: isNew) }
        }
    }
    private func addNew() { editing = Product(name: ""); isNew = true; showEditor = true }
    private func edit(_ p: Product) { editing = p; isNew = false; showEditor = true }
}

struct ProductRow: View {
    @EnvironmentObject var store: DataStore
    let product: Product
    var body: some View {
        Card {
            HStack(spacing: 12) {
                ZStack {
                    RoundedRectangle(cornerRadius: 12).fill(product.category.tint.opacity(0.15)).frame(width: 46, height: 46)
                    Image(systemName: product.category.icon).foregroundColor(product.category.tint).font(.system(size: 18, weight: .bold))
                }
                VStack(alignment: .leading, spacing: 3) {
                    HStack(spacing: 6) {
                        Text(product.name).font(FStallFont.headline(15)).foregroundColor(Theme.textPrimary).lineLimit(1)
                        if product.seasonal {
                            Image(systemName: "sun.max.fill").font(.system(size: 10)).foregroundColor(product.inSeason ? Theme.fresh : Theme.textMuted)
                        }
                    }
                    Text("\(product.unit.rawValue) · \(trimmedNum(product.currentStock)) in stock")
                        .font(FStallFont.body(12)).foregroundColor(Theme.textSecondary)
                }
                Spacer()
                VStack(alignment: .trailing, spacing: 4) {
                    Text(store.money(product.effectivePrice)).font(FStallFont.title(16)).foregroundColor(Theme.price)
                    if product.isLow { StatusBadge(text: product.isOut ? "Out" : "Low", color: Theme.warn, icon: "exclamationmark.triangle.fill") }
                }
            }
        }
    }
}

// MARK: - 04 Pricing

struct PricingView: View {
    @EnvironmentObject var store: DataStore
    @EnvironmentObject var toast: ToastCenter
    @State private var drafts: [Product] = []

    var body: some View {
        Screen {
            ScreenHero(title: "Pricing", subtitle: "Price products for the honesty box.",
                       icon: "tag.fill", tint: Theme.price)

            if drafts.isEmpty {
                Card { EmptyStateView(icon: "tag", title: "No products", message: "Add products to set prices.") }
            } else {
                ForEach(drafts.indices, id: \.self) { i in pricingRow(i) }
                VStack(spacing: 10) {
                    Button { saveAll() } label: { Text("Set Pricing") }.fsButton(.primary)
                    HStack(spacing: 10) {
                        Button { saveAll() } label: { Text("Keep Pricing") }.fsButton(.fresh)
                        Button { reload(); toast.show("Reset") } label: { Text("Clear Fields") }.fsButton(.secondary)
                    }
                    NavigationLink(destination: StockLevelsView()) {
                        ActionLabel(title: "Open Stock Levels", icon: "shippingbox.fill", kind: .action)
                    }
                }
            }
        }
        .navigationTitle("Pricing")
        .onAppear(perform: reload)
    }

    private func pricingRow(_ i: Int) -> some View {
        Card {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Image(systemName: drafts[i].category.icon).foregroundColor(drafts[i].category.tint)
                    Text(drafts[i].name).font(FStallFont.headline(15)).foregroundColor(Theme.textPrimary)
                    Spacer()
                    VStack(alignment: .trailing, spacing: 0) {
                        Text("Box price").font(FStallFont.body(10)).foregroundColor(Theme.textMuted)
                        Text(store.money(Pricing.apply(drafts[i].rounding, to: drafts[i].price)))
                            .font(FStallFont.title(18)).foregroundColor(Theme.price)
                    }
                }
                HStack(spacing: 12) {
                    FSNumberField(title: "Price", value: $drafts[i].price, prefix: store.currency)
                    VStack(alignment: .leading, spacing: 6) {
                        Text("ROUNDING").font(FStallFont.headline(11)).foregroundColor(Theme.textMuted)
                        HStack(spacing: 6) {
                            ForEach(RoundingMode.allCases) { m in
                                SelectableChip(title: m.rawValue, isSelected: drafts[i].rounding == m, tint: Theme.action) {
                                    drafts[i].rounding = m
                                }
                            }
                        }
                    }
                }
                FSTextField(title: "Offer", text: $drafts[i].offer, icon: "rosette", placeholder: "Optional")
            }
        }
    }
    private func reload() { drafts = store.products }
    private func saveAll() {
        for p in drafts { store.updateProduct(p) }
        toast.show("Pricing saved")
    }
}

// MARK: - 10 Seasonal Availability

struct SeasonalView: View {
    @EnvironmentObject var store: DataStore
    @EnvironmentObject var toast: ToastCenter
    @State private var selectedID: UUID?
    @State private var stall = Stall(title: "")
    @State private var drafts: [Product] = []

    var body: some View {
        Screen {
            ScreenHero(title: "Seasonal Availability", subtitle: "Track what's in season.",
                       icon: "sun.max.fill", tint: Theme.fresh)

            if !store.stalls.isEmpty {
                StallPickerBar(selected: $selectedID)
                FSTextField(title: "In Season", text: $stall.inSeasonNote, icon: "leaf.fill")
                FSTextField(title: "Gluts (surplus)", text: $stall.gluts, icon: "arrow.up.circle.fill")
                FSTextField(title: "Gaps", text: $stall.gaps, icon: "arrow.down.circle.fill")
                FSTextField(title: "Swaps", text: $stall.swaps, icon: "arrow.left.arrow.right.circle.fill")
            }

            SectionHeader(title: "Seasonal Products", icon: "sparkles")
            let seasonal = drafts.indices.filter { drafts[$0].seasonal }
            if seasonal.isEmpty {
                Card { EmptyStateView(icon: "sun.max", title: "No seasonal products",
                                      message: "Mark products as seasonal in the product editor.") }
            } else {
                ForEach(seasonal, id: \.self) { i in
                    Toggle(isOn: $drafts[i].inSeason) {
                        HStack(spacing: 10) {
                            Image(systemName: drafts[i].category.icon).foregroundColor(drafts[i].category.tint)
                            Text(drafts[i].name).font(FStallFont.headline(15)).foregroundColor(Theme.textPrimary)
                            Text(drafts[i].inSeason ? "In season" : "Out of season")
                                .font(FStallFont.body(11)).foregroundColor(drafts[i].inSeason ? Theme.fresh : Theme.textMuted)
                        }
                    }
                    .toggleStyle(SwitchToggleStyle(tint: Theme.fresh))
                    .padding(12)
                    .background(RoundedRectangle(cornerRadius: 14).fill(Theme.card))
                    .overlay(RoundedRectangle(cornerRadius: 14).stroke(Theme.cardBorder, lineWidth: 1))
                }
            }

            VStack(spacing: 10) {
                Button { saveAll() } label: { Text("Set Seasonal") }.fsButton(.primary)
                HStack(spacing: 10) {
                    Button { saveAll() } label: { Text("Keep Seasonal") }.fsButton(.fresh)
                    Button { reload(); toast.show("Reset") } label: { Text("Clear Fields") }.fsButton(.secondary)
                }
                NavigationLink(destination: SpoilageView()) {
                    ActionLabel(title: "Open Spoilage & Waste", icon: "trash.fill", kind: .action)
                }
            }
        }
        .navigationTitle("Seasonal")
        .onAppear(perform: reload)
        .onChange(of: selectedID) { _ in stall = store.stall(selectedID) ?? store.stalls.first ?? Stall(title: "") }
    }
    private func reload() {
        drafts = store.products
        if selectedID == nil { selectedID = store.stalls.first?.id }
        stall = store.stall(selectedID) ?? store.stalls.first ?? Stall(title: "")
    }
    private func saveAll() {
        for p in drafts { store.updateProduct(p) }
        if !store.stalls.isEmpty { store.updateStall(stall) }
        toast.show("Seasonal saved")
    }
}

// MARK: - 13 Cost & Margin

struct CostMarginView: View {
    @EnvironmentObject var store: DataStore
    @EnvironmentObject var toast: ToastCenter
    @State private var drafts: [Product] = []

    private var totalMargin: Double {
        drafts.reduce(0) { $0 + $1.margin * max(0, $1.currentStock) }
    }

    var body: some View {
        Screen {
            ScreenHero(title: "Cost & Margin", subtitle: "Track cost vs price and margin.",
                       icon: "percent", tint: Theme.action)

            Card {
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Potential margin on stock").font(FStallFont.body(12)).foregroundColor(Theme.textSecondary)
                        Text(store.money(totalMargin)).font(FStallFont.display(26)).foregroundColor(Theme.fresh)
                    }
                    Spacer()
                    Image(systemName: "chart.line.uptrend.xyaxis").font(.system(size: 28)).foregroundColor(Theme.fresh)
                }
            }

            if drafts.isEmpty {
                Card { EmptyStateView(icon: "percent", title: "No products", message: "Add products to compute margins.") }
            } else {
                ForEach(drafts.indices, id: \.self) { i in marginRow(i) }
                VStack(spacing: 10) {
                    Button { saveAll() } label: { Text("Calculate") }.fsButton(.primary)
                    HStack(spacing: 10) {
                        Button { saveAll() } label: { Text("Keep Stats") }.fsButton(.fresh)
                        Button { reload(); toast.show("Reset") } label: { Text("Clear Fields") }.fsButton(.secondary)
                    }
                    if let first = store.stalls.first {
                        NavigationLink(destination: StallDetailView(stallID: first.id)) {
                            ActionLabel(title: "Open Stall Detail", icon: "storefront.fill", kind: .action)
                        }
                    }
                }
            }
        }
        .navigationTitle("Cost & Margin")
        .onAppear(perform: reload)
    }
    private func marginRow(_ i: Int) -> some View {
        let p = drafts[i]
        let pct = p.marginPct
        return Card {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Image(systemName: p.category.icon).foregroundColor(p.category.tint)
                    Text(p.name).font(FStallFont.headline(15)).foregroundColor(Theme.textPrimary)
                    Spacer()
                    Text("\(Int(pct))%").font(FStallFont.title(16)).foregroundColor(marginColor(pct))
                }
                HStack(spacing: 12) {
                    FSNumberField(title: "Cost", value: $drafts[i].cost, prefix: store.currency)
                    FSNumberField(title: "Price", value: $drafts[i].price, prefix: store.currency)
                }
                GeometryReader { g in
                    ZStack(alignment: .leading) {
                        Capsule().fill(Theme.bgSecondary).frame(height: 8)
                        Capsule().fill(marginColor(pct)).frame(width: g.size.width * CGFloat(min(1, max(0, pct/100))), height: 8)
                    }
                }.frame(height: 8)
                HStack {
                    Text("Margin \(store.money(p.margin)) / \(p.unit.rawValue)").font(FStallFont.body(12)).foregroundColor(Theme.textSecondary)
                    Spacer()
                }
            }
        }
    }
    private func marginColor(_ pct: Double) -> Color {
        pct >= 50 ? Theme.fresh : (pct >= 25 ? Theme.warn : Theme.danger)
    }
    private func reload() { drafts = store.products }
    private func saveAll() { for p in drafts { store.updateProduct(p) }; toast.show("Margins saved") }
}
