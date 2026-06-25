//
//  Models.swift
//  Farm Stall
//
//  All Codable domain models + supporting enums.
//  The engine centres on Product (stock + par + price + cost + season)
//  and per-stall reconciliation of expected vs actual cash.
//

import SwiftUI

// MARK: - Enumerations

enum StallType: String, Codable, CaseIterable, Identifiable {
    case honestyBox = "Honesty Box"
    case staffed    = "Staffed Stall"
    case pickup     = "Pickup Shed"
    var id: String { rawValue }
    var icon: String {
        switch self {
        case .honestyBox: return "shippingbox.fill"
        case .staffed:    return "person.fill"
        case .pickup:     return "house.fill"
        }
    }
    var blurb: String {
        switch self {
        case .honestyBox: return "Cash box, self-serve, trust based."
        case .staffed:    return "You or family attend the stall."
        case .pickup:     return "Pre-orders collected from a shed."
        }
    }
}

enum UseFrequency: String, Codable, CaseIterable, Identifiable {
    case daily = "Daily"
    case fewWeek = "Few / week"
    case weekend = "Weekends"
    var id: String { rawValue }
}

enum ProductCategory: String, Codable, CaseIterable, Identifiable {
    case eggs = "Eggs"
    case veg = "Veg"
    case herbs = "Herbs"
    case fruit = "Fruit"
    case honey = "Honey"
    case preserves = "Preserves"
    case dairy = "Dairy"
    case other = "Other"
    var id: String { rawValue }
    var icon: String {
        switch self {
        case .eggs: return "oval.portrait.fill"
        case .veg: return "carrot.fill"
        case .herbs: return "leaf.fill"
        case .fruit: return "applelogo"
        case .honey: return "drop.fill"
        case .preserves: return "takeoutbag.and.cup.and.straw.fill"
        case .dairy: return "cup.and.saucer.fill"
        case .other: return "basket.fill"
        }
    }
    var tint: Color {
        switch self {
        case .eggs: return Theme.primary
        case .veg, .herbs: return Theme.fresh
        case .fruit: return Theme.price
        case .honey: return Theme.primaryGlow
        case .preserves: return Theme.action
        case .dairy: return Theme.textSecondary
        case .other: return Theme.textMuted
        }
    }
}

enum ProductUnit: String, Codable, CaseIterable, Identifiable {
    case each = "each"
    case dozen = "dozen"
    case halfDozen = "½ doz"
    case kg = "kg"
    case gram = "100g"
    case bunch = "bunch"
    case jar = "jar"
    case punnet = "punnet"
    case tray = "tray"
    case litre = "litre"
    var id: String { rawValue }
}

enum RoundingMode: String, Codable, CaseIterable, Identifiable {
    case round = "Round"
    case exact = "Exact"
    case mixed = "Mixed"
    var id: String { rawValue }
    var blurb: String {
        switch self {
        case .round: return "Snap to easy cash amounts"
        case .exact: return "Keep precise prices"
        case .mixed: return "Round big, keep small exact"
        }
    }
}

enum StallStatus: String, Codable, CaseIterable, Identifiable {
    case normal = "Normal"
    case working = "In Work"
    case attention = "Attention"
    case shortfall = "Shortfall"
    var id: String { rawValue }
    var color: Color {
        switch self {
        case .normal: return Theme.fresh
        case .working: return Theme.primary
        case .attention: return Theme.warn
        case .shortfall: return Theme.danger
        }
    }
    var icon: String {
        switch self {
        case .normal: return "checkmark.seal.fill"
        case .working: return "hammer.fill"
        case .attention: return "exclamationmark.triangle.fill"
        case .shortfall: return "xmark.octagon.fill"
        }
    }
}

enum ReminderType: String, Codable, CaseIterable, Identifiable {
    case restock = "Restock Stall"
    case cash = "Collect Cash / Reconcile"
    case pricing = "Update Price Signs"
    case spoilage = "Clear Unfresh Stock"
    case inspection = "Stall Check"
    var id: String { rawValue }
    var icon: String {
        switch self {
        case .restock: return "tray.and.arrow.down.fill"
        case .cash: return "banknote.fill"
        case .pricing: return "tag.fill"
        case .spoilage: return "trash.fill"
        case .inspection: return "checklist"
        }
    }
    var tint: Color {
        switch self {
        case .restock: return Theme.primary
        case .cash: return Theme.fresh
        case .pricing: return Theme.action
        case .spoilage: return Theme.price
        case .inspection: return Theme.warn
        }
    }
}

enum RepeatRule: String, Codable, CaseIterable, Identifiable {
    case once = "Once"
    case daily = "Daily"
    case weekly = "Weekly"
    var id: String { rawValue }
}

enum Priority: String, Codable, CaseIterable, Identifiable {
    case low = "Low"
    case normal = "Normal"
    case high = "High"
    var id: String { rawValue }
    var color: Color {
        switch self {
        case .low: return Theme.textMuted
        case .normal: return Theme.primary
        case .high: return Theme.price
        }
    }
}

// MARK: - Product

struct Product: Identifiable, Codable, Equatable {
    var id = UUID()
    var name: String
    var category: ProductCategory = .other
    var unit: ProductUnit = .each
    var seasonal: Bool = false
    var inSeason: Bool = true

    // Pricing
    var price: Double = 0
    var cost: Double = 0
    var rounding: RoundingMode = .round
    var offer: String = ""
    var signage: String = ""

    // Stock
    var currentStock: Double = 0
    var parLevel: Double = 0          // minimum desired stock
    var lowAlert: Bool = true
    var updated: Date = Date()

    var notes: String = ""

    // Derived
    var margin: Double { price - cost }
    var marginPct: Double { price > 0 ? (margin / price) * 100 : 0 }
    var stockValue: Double { currentStock * price }
    var isLow: Bool { lowAlert && currentStock <= parLevel }
    var isOut: Bool { currentStock <= 0 }

    /// Rounded display price honoring the product's rounding mode.
    var effectivePrice: Double { Pricing.apply(rounding, to: price) }
}

// MARK: - Stall

struct Stall: Identifiable, Codable, Equatable {
    var id = UUID()
    var title: String
    var type: StallType = .honestyBox
    var location: String = ""
    var notes: String = ""
    var status: StallStatus = .normal
    var priority: Priority = .normal
    var createdAt: Date = Date()
    var photoData: Data? = nil

    // Restock
    var restockDays: Set<Int> = []        // 1 = Sun ... 7 = Sat
    var bringList: String = ""
    var freshness: String = ""
    var rotation: String = "FIFO — oldest stock to the front"

    // Signage & display
    var priceSigns: String = ""
    var infoBoard: String = ""
    var presentation: String = ""
    var theftNote: String = ""

    // Seasonal
    var inSeasonNote: String = ""
    var gluts: String = ""
    var gaps: String = ""
    var swaps: String = ""

    // Material kit checklist
    var shelving: Bool = false
    var boxesTrays: Bool = false
    var signs: Bool = false
    var cashBox: Bool = false

    // Markup pins
    var markups: [MarkupPin] = []
}

struct MarkupPin: Identifiable, Codable, Equatable {
    var id = UUID()
    var x: Double          // 0..1 relative position
    var y: Double
    var caption: String
    var severity: Int      // 1...5
    var color: String      // hex string for the pin
}

// MARK: - Sales

struct SaleLine: Identifiable, Codable, Equatable {
    var id = UUID()
    var productID: UUID
    var qty: Double
    var unitPrice: Double
    var lineTotal: Double { qty * unitPrice }
}

struct SaleEntry: Identifiable, Codable, Equatable {
    var id = UUID()
    var stallID: UUID?
    var date: Date = Date()
    var lines: [SaleLine] = []
    var note: String = ""
    var takings: Double { lines.reduce(0) { $0 + $1.lineTotal } }
    var itemCount: Double { lines.reduce(0) { $0 + $1.qty } }
}

// MARK: - Honesty box reconciliation

struct Reconciliation: Identifiable, Codable, Equatable {
    var id = UUID()
    var stallID: UUID?
    var date: Date = Date()
    var expected: Double = 0
    var actual: Double = 0
    var notes: String = ""
    var difference: Double { actual - expected }
    var isShort: Bool { difference < -0.005 }
    var isOver: Bool { difference > 0.005 }
}

// MARK: - Spoilage / waste

struct WasteEntry: Identifiable, Codable, Equatable {
    var id = UUID()
    var stallID: UUID?
    var productID: UUID?
    var date: Date = Date()
    var unsold: Double = 0
    var spoiled: Double = 0
    var markdown: Double = 0     // markdown price applied
    var compost: Bool = false
    var note: String = ""
}

// MARK: - Reminders

struct StallReminder: Identifiable, Codable, Equatable {
    var id = UUID()
    var type: ReminderType
    var date: Date
    var repeats: RepeatRule = .once
    var target: String = ""        // stall / product label
    var enabled: Bool = true
    var notifID: String { "fs_reminder_\(id.uuidString)" }
}

// MARK: - Period sign-off

struct SignoffRecord: Identifiable, Codable, Equatable {
    var id = UUID()
    var stallTitle: String
    var reviewer: String
    var result: String
    var comment: String
    var date: Date = Date()
    var signature: [SignatureStroke] = []
}

struct SignatureStroke: Codable, Equatable {
    var points: [CGPointCodable]
}

/// Codable wrapper for CGPoint so signatures persist to JSON.
struct CGPointCodable: Codable, Equatable {
    var x: Double
    var y: Double
    init(_ p: CGPoint) { x = Double(p.x); y = Double(p.y) }
    var cg: CGPoint { CGPoint(x: x, y: y) }
}

// MARK: - Cycle board (day plan)

struct DayPlan: Identifiable, Codable, Equatable {
    var id = UUID()
    var stallID: UUID?
    var date: Date = Date()
    var todayNote: String = ""
    var restockNote: String = ""
    var reconcileNote: String = ""
    var extraNote: String = ""
}

// MARK: - Pricing engine

enum Pricing {
    /// Convenient-cash rounding for an honesty box.
    static func apply(_ mode: RoundingMode, to value: Double) -> Double {
        switch mode {
        case .exact:
            return (value * 100).rounded() / 100
        case .round:
            // snap to nearest 0.50
            return (value * 2).rounded() / 2
        case .mixed:
            // values >= 5 snap to whole, smaller snap to 0.50
            if value >= 5 { return value.rounded() }
            return (value * 2).rounded() / 2
        }
    }

    static func format(_ value: Double, currency: String) -> String {
        let rounded = (value * 100).rounded() / 100
        if rounded == rounded.rounded() {
            return "\(currency)\(Int(rounded))"
        }
        return String(format: "\(currency)%.2f", rounded)
    }
}
