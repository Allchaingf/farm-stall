//
//  DataStore.swift
//  Farm Stall
//
//  App-wide ObservableObject (MVVM model layer). Holds every collection,
//  persists to a JSON file in Documents, exposes CRUD + analytics, and
//  can seed a full sample stall.
//

import SwiftUI
import Combine

// Snapshot persisted to disk.
private struct DataSnapshot: Codable {
    var products: [Product]
    var stalls: [Stall]
    var sales: [SaleEntry]
    var reconciliations: [Reconciliation]
    var wastes: [WasteEntry]
    var reminders: [StallReminder]
    var signoffs: [SignoffRecord]
    var dayPlans: [DayPlan]
}

final class DataStore: ObservableObject {

    @Published var products: [Product] = []        { didSet { persist() } }
    @Published var stalls: [Stall] = []            { didSet { persist() } }
    @Published var sales: [SaleEntry] = []          { didSet { persist() } }
    @Published var reconciliations: [Reconciliation] = [] { didSet { persist() } }
    @Published var wastes: [WasteEntry] = []        { didSet { persist() } }
    @Published var reminders: [StallReminder] = []  { didSet { persist() } }
    @Published var signoffs: [SignoffRecord] = []   { didSet { persist() } }
    @Published var dayPlans: [DayPlan] = []         { didSet { persist() } }

    @Published var currencyCode: String = UserDefaults.standard.string(forKey: "currency") ?? "$"

    private var loaded = false
    private let fileURL: URL = {
        let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        return docs.appendingPathComponent("farmstall_data.json")
    }()

    var currency: String { currencyCode }

    init() { load() }

    func setCurrency(_ c: String) {
        currencyCode = c
        UserDefaults.standard.set(c, forKey: "currency")
    }

    /// Sync currency from UserDefaults (e.g. after onboarding wrote it).
    func syncCurrencyFromDefaults() {
        if let c = UserDefaults.standard.string(forKey: "currency") { currencyCode = c }
    }

    /// Export the full data set as a JSON file for local sharing/backup.
    func exportJSON() -> URL? {
        let snap = DataSnapshot(products: products, stalls: stalls, sales: sales,
                                reconciliations: reconciliations, wastes: wastes,
                                reminders: reminders, signoffs: signoffs, dayPlans: dayPlans)
        let encoder = JSONEncoder(); encoder.outputFormatting = .prettyPrinted
        guard let data = try? encoder.encode(snap) else { return nil }
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("FarmStallBackup.json")
        try? data.write(to: url, options: .atomic)
        return url
    }

    // MARK: - Persistence

    private func persist() {
        guard loaded else { return }
        let snap = DataSnapshot(products: products, stalls: stalls, sales: sales,
                                reconciliations: reconciliations, wastes: wastes,
                                reminders: reminders, signoffs: signoffs, dayPlans: dayPlans)
        DispatchQueue.global(qos: .utility).async {
            if let data = try? JSONEncoder().encode(snap) {
                try? data.write(to: self.fileURL, options: .atomic)
            }
        }
    }

    private func load() {
        defer { loaded = true }
        guard let data = try? Data(contentsOf: fileURL),
              let snap = try? JSONDecoder().decode(DataSnapshot.self, from: data) else { return }
        products = snap.products
        stalls = snap.stalls
        sales = snap.sales
        reconciliations = snap.reconciliations
        wastes = snap.wastes
        reminders = snap.reminders
        signoffs = snap.signoffs
        dayPlans = snap.dayPlans
    }

    func money(_ value: Double) -> String { Pricing.format(value, currency: currency) }

    // MARK: - Product CRUD

    func addProduct(_ p: Product) { products.insert(p, at: 0) }
    func updateProduct(_ p: Product) {
        if let i = products.firstIndex(where: { $0.id == p.id }) { products[i] = p }
    }
    func deleteProduct(_ p: Product) { products.removeAll { $0.id == p.id } }
    func deleteProducts(at offsets: IndexSet) { products.remove(atOffsets: offsets) }

    func adjustStock(_ p: Product, by delta: Double) {
        guard let i = products.firstIndex(where: { $0.id == p.id }) else { return }
        products[i].currentStock = max(0, products[i].currentStock + delta)
        products[i].updated = Date()
    }

    func product(_ id: UUID?) -> Product? {
        guard let id = id else { return nil }
        return products.first { $0.id == id }
    }

    // MARK: - Stall CRUD

    func addStall(_ s: Stall) { stalls.insert(s, at: 0) }
    func updateStall(_ s: Stall) {
        if let i = stalls.firstIndex(where: { $0.id == s.id }) { stalls[i] = s }
    }
    func deleteStall(_ s: Stall) { stalls.removeAll { $0.id == s.id } }
    func duplicateStall(_ s: Stall) {
        var copy = s
        copy.id = UUID()
        copy.title = s.title + " Copy"
        copy.createdAt = Date()
        stalls.insert(copy, at: 0)
    }
    func stall(_ id: UUID?) -> Stall? {
        guard let id = id else { return nil }
        return stalls.first { $0.id == id }
    }

    // MARK: - Sales

    func addSale(_ s: SaleEntry) {
        sales.insert(s, at: 0)
        // Decrement stock by sold quantities.
        for line in s.lines {
            if let i = products.firstIndex(where: { $0.id == line.productID }) {
                products[i].currentStock = max(0, products[i].currentStock - line.qty)
                products[i].updated = Date()
            }
        }
    }
    func deleteSale(_ s: SaleEntry) { sales.removeAll { $0.id == s.id } }

    // MARK: - Reconciliation

    func addReconciliation(_ r: Reconciliation) { reconciliations.insert(r, at: 0) }
    func deleteReconciliation(_ r: Reconciliation) { reconciliations.removeAll { $0.id == r.id } }

    // MARK: - Waste

    func addWaste(_ w: WasteEntry) { wastes.insert(w, at: 0) }
    func deleteWaste(_ w: WasteEntry) { wastes.removeAll { $0.id == w.id } }

    // MARK: - Reminders

    func addReminder(_ r: StallReminder) {
        reminders.insert(r, at: 0)
        NotificationManager.shared.schedule(r)
    }
    func updateReminder(_ r: StallReminder) {
        if let i = reminders.firstIndex(where: { $0.id == r.id }) { reminders[i] = r }
        NotificationManager.shared.schedule(r)
    }
    func deleteReminder(_ r: StallReminder) {
        NotificationManager.shared.cancel(r)
        reminders.removeAll { $0.id == r.id }
    }
    func toggleReminder(_ r: StallReminder) {
        guard let i = reminders.firstIndex(where: { $0.id == r.id }) else { return }
        reminders[i].enabled.toggle()
        NotificationManager.shared.schedule(reminders[i])
    }

    // MARK: - Sign-off

    func addSignoff(_ s: SignoffRecord) { signoffs.insert(s, at: 0) }
    func deleteSignoff(_ s: SignoffRecord) { signoffs.removeAll { $0.id == s.id } }

    // MARK: - Day plans

    func addDayPlan(_ p: DayPlan) { dayPlans.insert(p, at: 0) }
    func deleteDayPlan(_ p: DayPlan) { dayPlans.removeAll { $0.id == p.id } }

    // MARK: - Analytics

    var lowStockProducts: [Product] { products.filter { $0.isLow } }
    var outOfStockProducts: [Product] { products.filter { $0.isOut } }
    var seasonalActive: [Product] { products.filter { $0.seasonal && $0.inSeason } }

    var totalStockValue: Double { products.reduce(0) { $0 + $1.stockValue } }
    var totalSales: Double { sales.reduce(0) { $0 + $1.takings } }

    /// Overall stall health 0...1 — driven by stock coverage vs par + reconciliation health.
    var stallHealth: Double {
        guard !products.isEmpty else { return 1 }
        let healthy = products.filter { !$0.isLow }.count
        let stockScore = Double(healthy) / Double(products.count)
        let recScore: Double
        if let last = reconciliations.first {
            recScore = last.isShort ? 0.5 : 1.0
        } else { recScore = 0.85 }
        return min(1, max(0, stockScore * 0.7 + recScore * 0.3))
    }

    var totalShortfall: Double {
        reconciliations.reduce(0) { $0 + min(0, $1.difference) }
    }

    var lastReconciliation: Reconciliation? { reconciliations.first }

    /// Aggregate sold quantity and takings per product across all sales.
    func salesByProduct() -> [(product: Product, qty: Double, takings: Double)] {
        var qtyMap: [UUID: Double] = [:]
        var takeMap: [UUID: Double] = [:]
        for sale in sales {
            for line in sale.lines {
                qtyMap[line.productID, default: 0] += line.qty
                takeMap[line.productID, default: 0] += line.lineTotal
            }
        }
        return products.compactMap { p in
            let q = qtyMap[p.id] ?? 0
            guard q > 0 else { return nil }
            return (p, q, takeMap[p.id] ?? 0)
        }.sorted { $0.takings > $1.takings }
    }

    /// Expected takings from current stock vs par (what should sell down to par).
    func expectedFromStock(for stallID: UUID? = nil) -> Double {
        products.reduce(0) { acc, p in
            let sellable = max(0, p.currentStock - p.parLevel)
            return acc + sellable * p.effectivePrice
        }
    }

    func salesFor(_ stallID: UUID?) -> [SaleEntry] {
        guard let id = stallID else { return sales }
        return sales.filter { $0.stallID == id }
    }

    func wasteTotalValue() -> Double {
        wastes.reduce(0) { acc, w in
            let p = product(w.productID)
            let unit = p?.effectivePrice ?? 0
            return acc + (w.unsold + w.spoiled) * unit
        }
    }

    var totalWasteUnits: Double { wastes.reduce(0) { $0 + $1.unsold + $1.spoiled } }

    // MARK: - Reset / sample

    func resetAll() {
        NotificationManager.shared.cancelAll()
        products = []; stalls = []; sales = []; reconciliations = []
        wastes = []; reminders = []; signoffs = []; dayPlans = []
    }

    func loadSampleIfEmpty() {
        guard products.isEmpty && stalls.isEmpty else { return }
        seedSample()
    }

    /// Build a complete demo stall with assortment, stock, prices, sales and a reconciliation.
    func seedSample() {
        var eggs = Product(name: "Free-Range Eggs", category: .eggs, unit: .halfDozen,
                           seasonal: false, inSeason: true, price: 3.50, cost: 1.20,
                           rounding: .round, currentStock: 18, parLevel: 6)
        eggs.signage = "Laid this week"
        var toms = Product(name: "Cherry Tomatoes", category: .veg, unit: .punnet,
                           seasonal: true, inSeason: true, price: 2.50, cost: 0.60,
                           rounding: .round, currentStock: 9, parLevel: 4)
        var basil = Product(name: "Fresh Basil", category: .herbs, unit: .bunch,
                            seasonal: true, inSeason: true, price: 2.00, cost: 0.30,
                            rounding: .round, currentStock: 3, parLevel: 5)
        basil.offer = "2 for 3.50"
        let honey = Product(name: "Raw Honey", category: .honey, unit: .jar,
                            seasonal: false, inSeason: true, price: 8.00, cost: 3.00,
                            rounding: .mixed, currentStock: 5, parLevel: 2)
        var jam = Product(name: "Plum Jam", category: .preserves, unit: .jar,
                          seasonal: true, inSeason: false, price: 6.00, cost: 2.20,
                          rounding: .mixed, currentStock: 4, parLevel: 2)
        jam.notes = "Last of the autumn batch"
        let zucchini = Product(name: "Zucchini", category: .veg, unit: .kg,
                               seasonal: true, inSeason: true, price: 3.00, cost: 0.50,
                               rounding: .round, currentStock: 2, parLevel: 4)

        products = [eggs, toms, basil, honey, jam, zucchini]

        var stall = Stall(title: "Roadside Honesty Box", type: .honestyBox,
                          location: "Front gate, Maple Lane", notes: "Cash box bolted to the post.")
        stall.status = .normal
        stall.restockDays = [2, 5]   // Mon & Thu
        stall.bringList = "Eggs, tomatoes, basil, refill change float"
        stall.freshness = "Eggs ≤ 7 days, herbs same-day cut"
        stall.priceSigns = "Chalk board + laminated tags"
        stall.infoBoard = "Pay into the wooden box. Thank you!"
        stall.presentation = "Eggs front, jars on top shelf"
        stall.theftNote = "Empty box at dusk"
        stall.inSeasonNote = "Tomatoes, zucchini, basil peaking"
        stall.gluts = "Zucchini glut — bundle 2-for-1"
        stall.gaps = "No berries yet"
        stall.swaps = "Swap jam shelf for fresh herbs"
        stall.shelving = true; stall.boxesTrays = true; stall.signs = true; stall.cashBox = true
        stall.markups = [
            MarkupPin(x: 0.25, y: 0.35, caption: "Egg shelf", severity: 2, color: "E0982A"),
            MarkupPin(x: 0.7, y: 0.5, caption: "Cash box", severity: 1, color: "5FA84A")
        ]
        stalls = [stall]

        let sale1 = SaleEntry(stallID: stall.id, date: Date().addingTimeInterval(-86400),
                              lines: [SaleLine(productID: eggs.id, qty: 4, unitPrice: 3.50),
                                      SaleLine(productID: toms.id, qty: 3, unitPrice: 2.50)],
                              note: "Morning rush")
        let sale2 = SaleEntry(stallID: stall.id, date: Date(),
                              lines: [SaleLine(productID: honey.id, qty: 1, unitPrice: 8.00),
                                      SaleLine(productID: basil.id, qty: 2, unitPrice: 2.00)])
        sales = [sale2, sale1]

        reconciliations = [Reconciliation(stallID: stall.id, date: Date(),
                                          expected: 29.50, actual: 27.00,
                                          notes: "Two dollars light — small coins maybe taken.")]

        wastes = [WasteEntry(stallID: stall.id, productID: basil.id, date: Date(),
                             unsold: 1, spoiled: 1, markdown: 1.0, compost: true,
                             note: "Wilted basil to compost")]

        let cal = Calendar.current
        let nine = cal.date(bySettingHour: 8, minute: 0, second: 0, of: Date()) ?? Date()
        reminders = [
            StallReminder(type: .restock, date: nine, repeats: .weekly, target: stall.title),
            StallReminder(type: .cash, date: cal.date(byAdding: .hour, value: 10, to: nine) ?? nine,
                          repeats: .daily, target: stall.title)
        ]
        reminders.forEach { NotificationManager.shared.schedule($0) }
    }
}
