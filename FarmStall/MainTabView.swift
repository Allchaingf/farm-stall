//
//  MainTabView.swift
//  Farm Stall
//
//  Custom themed tab bar over the five sections.
//

import SwiftUI

enum AppTab: Int, CaseIterable, Identifiable {
    case stall, products, stock, sales, reports
    var id: Int { rawValue }
    var title: String {
        switch self {
        case .stall: return "Stall"
        case .products: return "Products"
        case .stock: return "Stock"
        case .sales: return "Sales"
        case .reports: return "Reports"
        }
    }
    var icon: String {
        switch self {
        case .stall: return "storefront.fill"
        case .products: return "list.bullet.rectangle.fill"
        case .stock: return "shippingbox.fill"
        case .sales: return "banknote.fill"
        case .reports: return "chart.bar.doc.horizontal.fill"
        }
    }
}

struct MainTabView: View {
    @EnvironmentObject var toast: ToastCenter
    @EnvironmentObject var store: DataStore
    @State private var tab: AppTab = .stall

    var body: some View {
        ZStack(alignment: .bottom) {
            Theme.bg.ignoresSafeArea()

            Group {
                switch tab {
                case .stall:    StallTabView()
                case .products: ProductsTabView()
                case .stock:    StockTabView()
                case .sales:    SalesTabView()
                case .reports:  ReportsTabView()
                }
            }
            .padding(.bottom, 8)

            tabBar
            ToastOverlay(center: toast)
        }
        .onAppear {
            NotificationManager.shared.requestAuthorization()
            UITabBar.appearance().isHidden = true
            configureNavBar()
            store.syncCurrencyFromDefaults()
        }
    }

    private var tabBar: some View {
        HStack(spacing: 0) {
            ForEach(AppTab.allCases) { t in
                Button {
                    withAnimation(.spring(response: 0.35, dampingFraction: 0.7)) { tab = t }
                } label: {
                    VStack(spacing: 4) {
                        Image(systemName: t.icon)
                            .font(.system(size: 18, weight: .bold))
                            .scaleEffect(tab == t ? 1.12 : 1)
                        Text(t.title).font(FStallFont.headline(10))
                    }
                    .foregroundColor(tab == t ? Theme.primary : Theme.textMuted)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 8)
                    .background(
                        ZStack {
                            if tab == t {
                                RoundedRectangle(cornerRadius: 12, style: .continuous)
                                    .fill(Theme.primary.opacity(0.14))
                                    .matchedGeometryEffectCompat(id: "tabpill")
                            }
                        }
                    )
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 6)
        .background(
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .fill(Theme.card)
                .shadow(color: Theme.shadow, radius: 14, y: -2)
        )
        .overlay(RoundedRectangle(cornerRadius: 22, style: .continuous).stroke(Theme.cardBorder, lineWidth: 1))
        .padding(.horizontal, 14)
        .padding(.bottom, 6)
    }
}

// Lightweight matchedGeometry shim kept simple for iOS 14 reliability.
private extension View {
    func matchedGeometryEffectCompat(id: String) -> some View { self }
}

private extension MainTabView {
    func configureNavBar() {
        let nav = UINavigationBarAppearance()
        nav.configureWithOpaqueBackground()
        nav.backgroundColor = UIColor(Theme.bg)
        nav.shadowColor = .clear
        let titleFont = UIFont.systemFont(ofSize: 17, weight: .bold)
        let largeFont = UIFont.systemFont(ofSize: 30, weight: .heavy)
        let rounded: (UIFont) -> UIFont = { base in
            if let d = base.fontDescriptor.withDesign(.rounded) { return UIFont(descriptor: d, size: base.pointSize) }
            return base
        }
        nav.titleTextAttributes = [.foregroundColor: UIColor(Theme.textPrimary), .font: rounded(titleFont)]
        nav.largeTitleTextAttributes = [.foregroundColor: UIColor(Theme.textPrimary), .font: rounded(largeFont)]
        UINavigationBar.appearance().standardAppearance = nav
        UINavigationBar.appearance().scrollEdgeAppearance = nav
        UINavigationBar.appearance().compactAppearance = nav
        UINavigationBar.appearance().tintColor = UIColor(Theme.primary)
    }
}
