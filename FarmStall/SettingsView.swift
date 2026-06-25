//
//  SettingsView.swift
//  Farm Stall
//
//  Fully wired settings: appearance (live), currency, default rounding,
//  notifications master switch, sample/reset/export data, replay onboarding.
//

import SwiftUI

struct SettingsView: View {
    @EnvironmentObject var store: DataStore
    @EnvironmentObject var toast: ToastCenter

    @AppStorage("appearance") private var appearance: AppAppearance = .system
    @AppStorage("currency") private var currency = "$"
    @AppStorage("defaultRounding") private var defaultRounding = RoundingMode.round.rawValue
    @AppStorage("notificationsEnabled") private var notificationsEnabled = true
    @AppStorage("hasCompletedOnboarding") private var hasOnboarded = true

    @State private var showResetSheet = false
    @State private var showShare = false
    @State private var shareURL: URL? = nil

    private let currencies = ["$", "£", "€", "R", "A$", "₹"]

    var body: some View {
        Screen {
            ScreenHero(title: "Settings", subtitle: "Theme, currency, data & backup.",
                       icon: "gearshape.fill", tint: Theme.fresh)

            // Appearance
            Card {
                VStack(alignment: .leading, spacing: 12) {
                    SectionHeader(title: "Appearance", icon: "paintbrush.fill")
                    HStack(spacing: 10) {
                        ForEach(AppAppearance.allCases) { mode in
                            Button { withAnimation { appearance = mode } } label: {
                                VStack(spacing: 8) {
                                    Image(systemName: mode.icon).font(.system(size: 20, weight: .bold))
                                    Text(mode.label).font(FStallFont.headline(13))
                                }
                                .foregroundColor(appearance == mode ? .white : Theme.textSecondary)
                                .frame(maxWidth: .infinity).padding(.vertical, 14)
                                .background(
                                    ZStack {
                                        RoundedRectangle(cornerRadius: 13).fill(Theme.bgSecondary)
                                        if appearance == mode { RoundedRectangle(cornerRadius: 13).fill(Theme.primaryGradient) }
                                    }
                                )
                                .overlay(RoundedRectangle(cornerRadius: 13).stroke(appearance == mode ? Theme.primary : Theme.cardBorder, lineWidth: appearance == mode ? 2 : 1))
                            }.buttonStyle(.plain)
                        }
                    }
                    Text("Changes the whole app instantly.").font(FStallFont.body(12)).foregroundColor(Theme.textMuted)
                }
            }

            // Currency
            Card {
                VStack(alignment: .leading, spacing: 12) {
                    SectionHeader(title: "Currency", icon: "dollarsign.circle.fill", accent: Theme.fresh)
                    HStack(spacing: 8) {
                        ForEach(currencies, id: \.self) { c in
                            SelectableChip(title: c, isSelected: currency == c, tint: Theme.fresh) {
                                currency = c; store.setCurrency(c); toast.show("Currency set to \(c)")
                            }
                        }
                    }
                    Text("Sample price: \(store.money(8.5))").font(FStallFont.body(12)).foregroundColor(Theme.textSecondary)
                }
            }

            // Default rounding
            Card {
                VStack(alignment: .leading, spacing: 12) {
                    SectionHeader(title: "Default Rounding", icon: "tag.fill", accent: Theme.action)
                    HStack(spacing: 8) {
                        ForEach(RoundingMode.allCases) { m in
                            SelectableChip(title: m.rawValue, isSelected: defaultRounding == m.rawValue, tint: Theme.action) {
                                defaultRounding = m.rawValue
                            }
                        }
                    }
                    Text(RoundingMode(rawValue: defaultRounding)?.blurb ?? "")
                        .font(FStallFont.body(12)).foregroundColor(Theme.textSecondary)
                    Button { applyRoundingToAll() } label: {
                        Label("Apply to all products", systemImage: "wand.and.stars").font(FStallFont.headline(13))
                    }.fsButton(.secondary)
                }
            }

            // Notifications
            Card {
                VStack(alignment: .leading, spacing: 12) {
                    SectionHeader(title: "Notifications", icon: "bell.fill", accent: Theme.warn)
                    Toggle(isOn: $notificationsEnabled) {
                        Text("Enable stall reminders").font(FStallFont.headline(14)).foregroundColor(Theme.textPrimary)
                    }.toggleStyle(SwitchToggleStyle(tint: Theme.fresh))
                    .onChange(of: notificationsEnabled) { on in
                        if on {
                            NotificationManager.shared.requestAuthorization { _ in }
                            NotificationManager.shared.resync(store.reminders)
                            toast.show("Reminders on")
                        } else {
                            NotificationManager.shared.cancelAll()
                            toast.show("Reminders paused")
                        }
                    }
                    Text("\(store.reminders.filter{$0.enabled}.count) reminders scheduled. Manage them in Reminders Center.")
                        .font(FStallFont.body(12)).foregroundColor(Theme.textSecondary)
                }
            }

            // Data
            Card {
                VStack(alignment: .leading, spacing: 12) {
                    SectionHeader(title: "Data", icon: "externaldrive.fill")
                    InfoRow(label: "Products", value: "\(store.products.count)")
                    InfoRow(label: "Stalls", value: "\(store.stalls.count)")
                    InfoRow(label: "Sales", value: "\(store.sales.count)")
                    InfoRow(label: "Stored", value: "Locally on this device")
                    Divider().background(Theme.divider)
                    Button { store.seedSample(); store.syncCurrencyFromDefaults(); toast.show("Sample data loaded") } label: {
                        Label("Load Sample Stall", systemImage: "tray.and.arrow.down.fill").font(FStallFont.headline(14))
                    }.fsButton(.fresh)
                    Button { exportData() } label: {
                        Label("Export Data (JSON)", systemImage: "square.and.arrow.up").font(FStallFont.headline(14))
                    }.fsButton(.secondary)
                    Button { showResetSheet = true } label: {
                        Label("Reset All Data", systemImage: "trash.fill").font(FStallFont.headline(14))
                    }.fsButton(.danger)
                }
            }

            // Onboarding replay
            Card {
                VStack(alignment: .leading, spacing: 10) {
                    SectionHeader(title: "Onboarding", icon: "sparkles")
                    Button { hasOnboarded = false } label: {
                        Label("Replay Onboarding", systemImage: "arrow.counterclockwise").font(FStallFont.headline(14))
                    }.fsButton(.secondary)
                }
            }

            // About
            Card {
                VStack(alignment: .leading, spacing: 8) {
                    SectionHeader(title: "About", icon: "info.circle.fill")
                    Text("Farm Stall v1.0").font(FStallFont.headline(14)).foregroundColor(Theme.textPrimary)
                    Text("Pocket HQ for a roadside stall & honesty box. No account, no sign-up — everything stays local. Card payment data is never stored; only cash reconciliation.")
                        .font(FStallFont.body(13)).foregroundColor(Theme.textSecondary)
                }
            }
        }
        .navigationTitle("Settings")
        .actionSheet(isPresented: $showResetSheet) {
            ActionSheet(title: Text("Reset all data?"),
                        message: Text("This permanently deletes every stall, product, sale and reminder on this device."),
                        buttons: [
                            .destructive(Text("Delete everything")) { store.resetAll(); toast.show("All data reset") },
                            .cancel()
                        ])
        }
        .sheet(isPresented: $showShare) {
            if let url = shareURL { ShareSheet(items: [url]) }
        }
    }

    private func applyRoundingToAll() {
        guard let mode = RoundingMode(rawValue: defaultRounding) else { return }
        for var p in store.products { p.rounding = mode; store.updateProduct(p) }
        toast.show("Rounding applied to all")
    }
    private func exportData() {
        if let url = store.exportJSON() { shareURL = url; showShare = true; toast.show("Backup ready") }
        else { toast.show("Export failed") }
    }
}
