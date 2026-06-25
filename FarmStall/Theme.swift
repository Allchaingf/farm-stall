//
//  Theme.swift
//  Farm Stall
//
//  Design system: warm beige + amber farm-stall palette with full
//  light/dark adaptive colors, rounded typography and shared gradients.
//

import SwiftUI

// MARK: - Hex helpers

extension UIColor {
    convenience init(hex: UInt, alpha: CGFloat = 1.0) {
        let r = CGFloat((hex & 0xFF0000) >> 16) / 255.0
        let g = CGFloat((hex & 0x00FF00) >> 8) / 255.0
        let b = CGFloat(hex & 0x0000FF) / 255.0
        self.init(red: r, green: g, blue: b, alpha: alpha)
    }
}

extension Color {
    init(hex: UInt, alpha: Double = 1.0) {
        self.init(UIColor(hex: hex, alpha: CGFloat(alpha)))
    }

    /// Adaptive color that switches between two hex values for light/dark mode.
    static func adaptive(light: UInt, dark: UInt) -> Color {
        Color(UIColor { trait in
            trait.userInterfaceStyle == .dark ? UIColor(hex: dark) : UIColor(hex: light)
        })
    }
}

// MARK: - Theme palette

enum Theme {

    // Surfaces
    static let bg          = Color.adaptive(light: 0xFBF4E6, dark: 0x14110B)
    static let bgSecondary = Color.adaptive(light: 0xF3E8D2, dark: 0x1C1810)
    static let bgDepth     = Color.adaptive(light: 0xEBDCC0, dark: 0x0C0A06)

    static let card        = Color.adaptive(light: 0xFFFFFF, dark: 0x241F17)
    static let cardHover    = Color.adaptive(light: 0xFBF4E6, dark: 0x2C261B)
    static let cardBorder   = Color.adaptive(light: 0xE8D9BD, dark: 0x3A3120)
    static let divider      = Color.adaptive(light: 0xEFE2C7, dark: 0x2C2618)

    // Brand
    static let primary       = Color(hex: 0xE0982A)        // warm amber
    static let primaryActive  = Color(hex: 0xC27D18)
    static let primaryGlow    = Color(hex: 0xF4BE5A)

    static let fresh         = Color(hex: 0x5FA84A)        // green
    static let freshGlow      = Color(hex: 0x88C77A)

    static let price         = Color(hex: 0xD2553A)        // warm red (price/sale)
    static let priceGlow      = Color(hex: 0xE07C5F)

    static let action        = Color(hex: 0xEE8A3A)        // orange (action)
    static let actionGlow     = Color(hex: 0xF8AE66)

    static let danger        = Color(hex: 0xE5484D)        // shortfall / alert
    static let warn          = Color(hex: 0xF5B400)        // attention (low / reconcile)

    // Text
    static let textPrimary   = Color.adaptive(light: 0x3A2C12, dark: 0xF2E8D5)
    static let textSecondary = Color.adaptive(light: 0x6E5A2C, dark: 0xB8A57C)
    static let textMuted     = Color.adaptive(light: 0xA89464, dark: 0x7C6E4E)

    static let onPrimary     = Color(hex: 0x3A2806)
    static let onAction      = Color(hex: 0x3A1F08)

    // Gradients
    static var primaryGradient: LinearGradient {
        LinearGradient(colors: [primaryGlow, primary, primaryActive],
                       startPoint: .topLeading, endPoint: .bottomTrailing)
    }
    static var actionGradient: LinearGradient {
        LinearGradient(colors: [actionGlow, action],
                       startPoint: .topLeading, endPoint: .bottomTrailing)
    }
    static var freshGradient: LinearGradient {
        LinearGradient(colors: [freshGlow, fresh],
                       startPoint: .topLeading, endPoint: .bottomTrailing)
    }
    static var priceGradient: LinearGradient {
        LinearGradient(colors: [priceGlow, price],
                       startPoint: .topLeading, endPoint: .bottomTrailing)
    }
    static var backgroundGradient: LinearGradient {
        LinearGradient(colors: [bg, bgSecondary],
                       startPoint: .top, endPoint: .bottom)
    }

    // Effects
    static let amberGlow  = Color(hex: 0xE0982A, alpha: 0.22)
    static let greenGlow  = Color(hex: 0x5FA84A, alpha: 0.20)
    static let shadow     = Color(hex: 0x785A1E, alpha: 0.10)
}

// MARK: - Typography

enum FStallFont {
    static func display(_ size: CGFloat) -> Font { .system(size: size, weight: .heavy, design: .rounded) }
    static func title(_ size: CGFloat)   -> Font { .system(size: size, weight: .bold, design: .rounded) }
    static func headline(_ size: CGFloat) -> Font { .system(size: size, weight: .semibold, design: .rounded) }
    static func body(_ size: CGFloat)    -> Font { .system(size: size, weight: .regular, design: .rounded) }
    static func mono(_ size: CGFloat)    -> Font { .system(size: size, weight: .semibold, design: .monospaced) }
}

// MARK: - App appearance preference

enum AppAppearance: String, CaseIterable, Identifiable {
    case system, light, dark
    var id: String { rawValue }
    var label: String {
        switch self {
        case .system: return "System"
        case .light:  return "Light"
        case .dark:   return "Dark"
        }
    }
    var icon: String {
        switch self {
        case .system: return "circle.lefthalf.filled"
        case .light:  return "sun.max.fill"
        case .dark:   return "moon.stars.fill"
        }
    }
    var colorScheme: ColorScheme? {
        switch self {
        case .system: return nil
        case .light:  return .light
        case .dark:   return .dark
        }
    }
}
