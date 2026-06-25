//
//  ReportsTabView.swift
//  Farm Stall
//
//  Tab 5 "Reports" — hub + 18 Reports & Export (real PDF),
//  16 Reminders Center, plus history feed and Settings access.
//

import SwiftUI
import UIKit

// MARK: - Hub

struct ReportsTabView: View {
    @EnvironmentObject var store: DataStore

    var body: some View {
        NavigationView {
            Screen {
                ScreenHero(title: "Reports", subtitle: "Build a clean local report or PDF.",
                           icon: "chart.bar.doc.horizontal.fill")

                LazyVGrid(columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)], spacing: 12) {
                    StatTile(value: store.money(store.totalSales), label: "Takings", icon: "banknote.fill", tint: Theme.fresh)
                    StatTile(value: store.money(abs(store.totalShortfall)), label: "Shortfall", icon: "exclamationmark.triangle.fill", tint: Theme.danger)
                    StatTile(value: store.money(store.wasteTotalValue()), label: "Waste value", icon: "trash.fill", tint: Theme.price)
                    StatTile(value: "\(store.reminders.filter{$0.enabled}.count)", label: "Active reminders", icon: "bell.fill", tint: Theme.action)
                }

                VStack(spacing: 10) {
                    NavigationLink(destination: ReportsExportView()) {
                        HubRow(number: "18", title: "Reports & Export", subtitle: "Build a report or export a PDF.", icon: "doc.richtext.fill", tint: Theme.primary, hot: true)
                    }.buttonStyle(.plain)
                    NavigationLink(destination: RemindersCenterView()) {
                        HubRow(number: "16", title: "Reminders Center", subtitle: "Local nudges for the stall.", icon: "bell.badge.fill", tint: Theme.action)
                    }.buttonStyle(.plain)
                    NavigationLink(destination: SettingsView()) {
                        HubRow(number: "·", title: "Settings", subtitle: "Theme, currency, data & backup.", icon: "gearshape.fill", tint: Theme.fresh)
                    }.buttonStyle(.plain)
                }

                SectionHeader(title: "Recent Activity", icon: "clock.arrow.circlepath")
                let feed = activityFeed()
                if feed.isEmpty {
                    Card { EmptyStateView(icon: "clock", title: "No activity yet", message: "Log sales, stock and reconciliations to build history.") }
                } else {
                    ForEach(feed.indices, id: \.self) { i in
                        let item = feed[i]
                        Card {
                            HStack(spacing: 12) {
                                Image(systemName: item.icon).foregroundColor(item.color).frame(width: 22)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(item.title).font(FStallFont.headline(14)).foregroundColor(Theme.textPrimary)
                                    Text(item.detail).font(FStallFont.body(12)).foregroundColor(Theme.textSecondary)
                                }
                                Spacer()
                                Text(item.date).font(FStallFont.body(11)).foregroundColor(Theme.textMuted)
                            }
                        }
                    }
                }
            }
            .navigationTitle("Reports")
        }
        .navigationViewStyle(StackNavigationViewStyle())
    }

    private struct Activity { let icon: String; let color: Color; let title: String; let detail: String; let date: String; let sort: Date }
    private func activityFeed() -> [Activity] {
        var items: [Activity] = []
        for s in store.sales.prefix(10) {
            items.append(Activity(icon: "banknote.fill", color: Theme.fresh, title: "Sale logged",
                                  detail: "\(trimmedNum(s.itemCount)) items · \(store.money(s.takings))", date: dateStr(s.date), sort: s.date))
        }
        for r in store.reconciliations.prefix(10) {
            items.append(Activity(icon: r.isShort ? "exclamationmark.triangle.fill" : "checkmark.seal.fill",
                                  color: r.isShort ? Theme.danger : Theme.fresh, title: r.isShort ? "Box short" : "Box reconciled",
                                  detail: "Diff \(store.money(r.difference))", date: dateStr(r.date), sort: r.date))
        }
        for w in store.wastes.prefix(10) {
            items.append(Activity(icon: "trash.fill", color: Theme.price, title: "Waste logged",
                                  detail: "\(trimmedNum(w.unsold + w.spoiled)) units", date: dateStr(w.date), sort: w.date))
        }
        for s in store.signoffs.prefix(5) {
            items.append(Activity(icon: "signature", color: Theme.action, title: "Period signed off",
                                  detail: s.result, date: dateStr(s.date), sort: s.date))
        }
        return items.sorted { $0.sort > $1.sort }
    }
}

// MARK: - Report model

struct ReportSection: Identifiable {
    let id = UUID()
    let title: String
    let lines: [String]
}

enum ReportPeriod: String, CaseIterable, Identifiable {
    case week = "This Week", month = "This Month", all = "All Time"
    var id: String { rawValue }
    func contains(_ date: Date) -> Bool {
        let cal = Calendar.current
        switch self {
        case .week: return cal.isDate(date, equalTo: Date(), toGranularity: .weekOfYear)
        case .month: return cal.isDate(date, equalTo: Date(), toGranularity: .month)
        case .all: return true
        }
    }
}

// MARK: - 18 Reports & Export

struct ReportsExportView: View {
    @EnvironmentObject var store: DataStore
    @EnvironmentObject var toast: ToastCenter
    @Environment(\.presentationMode) private var presentation

    @State private var period: ReportPeriod = .month
    @State private var incAssortment = true
    @State private var incStock = true
    @State private var incSales = true
    @State private var incSeasonal = true
    @State private var incMargin = true
    @State private var notes = ""
    @State private var format = "PDF"

    @State private var sections: [ReportSection] = []
    @State private var showPreview = false
    @State private var shareURL: URL? = nil
    @State private var shareText: String? = nil
    @State private var showShare = false

    var body: some View {
        Screen {
            ScreenHero(title: "Reports & Export", subtitle: "Build a clean local report or PDF.",
                       icon: "doc.richtext.fill", tint: Theme.primary)

            LabeledPicker(title: "Period", selection: $period, options: ReportPeriod.allCases) { $0.rawValue }

            Card {
                VStack(spacing: 12) {
                    Text("INCLUDE SECTIONS").font(FStallFont.headline(11)).foregroundColor(Theme.textMuted)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    secToggle("Assortment", "list.bullet", $incAssortment)
                    secToggle("Stock & Restock", "shippingbox.fill", $incStock)
                    secToggle("Sales & Reconcile", "banknote.fill", $incSales)
                    secToggle("Seasonal", "sun.max.fill", $incSeasonal)
                    secToggle("Cost & Margin", "percent", $incMargin)
                }
            }

            VStack(alignment: .leading, spacing: 6) {
                Text("FORMAT").font(FStallFont.headline(11)).foregroundColor(Theme.textMuted)
                HStack(spacing: 8) {
                    ForEach(["PDF", "Text"], id: \.self) { f in
                        SelectableChip(title: f, isSelected: format == f) { format = f }
                    }
                }
            }
            FSTextEditor(title: "Notes", text: $notes, minHeight: 70)

            VStack(spacing: 10) {
                Button { generate() } label: { Text("Generate Report") }.fsButton(.primary)
                HStack(spacing: 10) {
                    Button { exportPDF() } label: { Text("Export PDF") }.fsButton(.fresh)
                    Button { shareTextReport() } label: { Text("Share Locally") }.fsButton(.action)
                }
                Button { presentation.wrappedValue.dismiss() } label: { Text("Back to Stall") }.fsButton(.secondary)
            }

            if showPreview {
                SectionHeader(title: "Preview", icon: "doc.text.magnifyingglass")
                ForEach(sections) { sec in
                    Card {
                        VStack(alignment: .leading, spacing: 8) {
                            Text(sec.title).font(FStallFont.title(16)).foregroundColor(Theme.primary)
                            ForEach(sec.lines.indices, id: \.self) { i in
                                Text(sec.lines[i]).font(FStallFont.body(13)).foregroundColor(Theme.textPrimary)
                            }
                        }
                    }
                }
            }
        }
        .navigationTitle("Reports & Export")
        .sheet(isPresented: $showShare) {
            if let url = shareURL { ShareSheet(items: [url]) }
            else if let txt = shareText { ShareSheet(items: [txt]) }
        }
    }

    private func secToggle(_ title: String, _ icon: String, _ b: Binding<Bool>) -> some View {
        Toggle(isOn: b) { Label(title, systemImage: icon).font(FStallFont.headline(14)).foregroundColor(Theme.textPrimary) }
            .toggleStyle(SwitchToggleStyle(tint: Theme.primary))
    }

    private func buildSections() -> [ReportSection] {
        var out: [ReportSection] = []
        out.append(ReportSection(title: "Farm Stall Report — \(period.rawValue)",
                                 lines: ["Generated \(dateTimeStr(Date()))",
                                         "Stalls: \(store.stalls.count) · Products: \(store.products.count)",
                                         notes.isEmpty ? "" : "Notes: \(notes)"].filter { !$0.isEmpty }))
        if incAssortment {
            var lines = store.products.map { "• \($0.name) — \($0.unit.rawValue) — \(store.money($0.effectivePrice))\($0.seasonal ? " (seasonal)" : "")" }
            if lines.isEmpty { lines = ["No products."] }
            out.append(ReportSection(title: "Assortment", lines: lines))
        }
        if incStock {
            var lines = store.products.map { "• \($0.name): \(trimmedNum($0.currentStock)) in stock / par \(trimmedNum($0.parLevel))\($0.isLow ? "  ⚠︎ LOW" : "")" }
            lines.append("Total stock value: \(store.money(store.totalStockValue))")
            out.append(ReportSection(title: "Stock & Restock", lines: lines))
        }
        if incSales {
            let sales = store.sales.filter { period.contains($0.date) }
            var lines = ["Sales count: \(sales.count)", "Takings: \(store.money(sales.reduce(0){$0+$1.takings}))"]
            for item in store.salesByProduct().prefix(8) { lines.append("• \(item.product.name): \(trimmedNum(item.qty)) sold — \(store.money(item.takings))") }
            let recs = store.reconciliations.filter { period.contains($0.date) }
            lines.append("Reconciliations: \(recs.count)")
            let short = recs.reduce(0) { $0 + Swift.min(0, $1.difference) }
            lines.append("Net shortfall: \(store.money(short))")
            out.append(ReportSection(title: "Sales & Reconciliation", lines: lines))
        }
        if incSeasonal {
            let seasonal = store.products.filter { $0.seasonal }
            var lines = seasonal.map { "• \($0.name): \($0.inSeason ? "in season" : "out of season")" }
            if lines.isEmpty { lines = ["No seasonal products."] }
            out.append(ReportSection(title: "Seasonal", lines: lines))
        }
        if incMargin {
            var lines = store.products.filter { $0.price > 0 }.map { "• \($0.name): cost \(store.money($0.cost)) → price \(store.money($0.effectivePrice)) (\(Int($0.marginPct))%)" }
            if lines.isEmpty { lines = ["No priced products."] }
            out.append(ReportSection(title: "Cost & Margin", lines: lines))
        }
        return out
    }

    private func generate() {
        sections = buildSections()
        withAnimation { showPreview = true }
        toast.show("Report generated")
    }

    private func exportPDF() {
        let secs = buildSections()
        if let url = ReportPDF.make(title: "Farm Stall Report", sections: secs) {
            shareURL = url; shareText = nil; showShare = true
            toast.show("PDF ready")
        } else { toast.show("Could not build PDF") }
    }

    private func shareTextReport() {
        let secs = buildSections()
        var text = ""
        for s in secs { text += "\n\(s.title)\n" + String(repeating: "—", count: 12) + "\n" + s.lines.joined(separator: "\n") + "\n" }
        shareText = text; shareURL = nil; showShare = true
        toast.show("Report ready to share")
    }
}

// MARK: - PDF builder

enum ReportPDF {
    static func make(title: String, sections: [ReportSection]) -> URL? {
        let pageW: CGFloat = 612, pageH: CGFloat = 792
        let margin: CGFloat = 44
        let renderer = UIGraphicsPDFRenderer(bounds: CGRect(x: 0, y: 0, width: pageW, height: pageH))
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("FarmStallReport.pdf")

        let titleAttr: [NSAttributedString.Key: Any] = [
            .font: UIFont.systemFont(ofSize: 24, weight: .heavy),
            .foregroundColor: UIColor(hex: 0xE0982A)]
        let headAttr: [NSAttributedString.Key: Any] = [
            .font: UIFont.systemFont(ofSize: 16, weight: .bold),
            .foregroundColor: UIColor(hex: 0x3A2C12)]
        let bodyAttr: [NSAttributedString.Key: Any] = [
            .font: UIFont.systemFont(ofSize: 12, weight: .regular),
            .foregroundColor: UIColor(hex: 0x3A2C12)]

        do {
            try renderer.writePDF(to: url) { ctx in
                ctx.beginPage()
                var y: CGFloat = margin

                func newPageIfNeeded(_ needed: CGFloat) {
                    if y + needed > pageH - margin { ctx.beginPage(); y = margin }
                }
                func draw(_ s: String, _ attr: [NSAttributedString.Key: Any], lineH: CGFloat) {
                    newPageIfNeeded(lineH)
                    (s as NSString).draw(in: CGRect(x: margin, y: y, width: pageW - margin*2, height: lineH), withAttributes: attr)
                    y += lineH
                }

                draw(title, titleAttr, lineH: 34)
                y += 6
                for sec in sections {
                    y += 8
                    draw(sec.title, headAttr, lineH: 22)
                    for line in sec.lines { draw(line, bodyAttr, lineH: 18) }
                }
            }
            return url
        } catch { return nil }
    }
}

// MARK: - 16 Reminders Center

struct RemindersCenterView: View {
    @EnvironmentObject var store: DataStore
    @EnvironmentObject var toast: ToastCenter

    @State private var type: ReminderType = .restock
    @State private var when = Calendar.current.date(bySettingHour: 8, minute: 0, second: 0, of: Date()) ?? Date()
    @State private var target = ""
    @State private var repeats: RepeatRule = .weekly
    @State private var authStatus = "Checking…"

    var body: some View {
        Screen {
            ScreenHero(title: "Reminders Center", subtitle: "Local nudges for the stall.",
                       icon: "bell.badge.fill", tint: Theme.action)

            Card {
                HStack(spacing: 12) {
                    Image(systemName: authStatus == "Authorized" ? "checkmark.seal.fill" : "bell.slash.fill")
                        .foregroundColor(authStatus == "Authorized" ? Theme.fresh : Theme.warn)
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Notifications: \(authStatus)").font(FStallFont.headline(14)).foregroundColor(Theme.textPrimary)
                        Text("Local only — restock, cash, price & freshness nudges.").font(FStallFont.body(12)).foregroundColor(Theme.textSecondary)
                    }
                    Spacer()
                    if authStatus != "Authorized" {
                        Button("Enable") { NotificationManager.shared.requestAuthorization { _ in refreshAuth() } }
                            .font(FStallFont.headline(13)).foregroundColor(Theme.primary)
                    }
                }
            }

            SectionHeader(title: "New Reminder", icon: "plus.circle.fill")
            VStack(alignment: .leading, spacing: 6) {
                Text("TYPE").font(FStallFont.headline(11)).foregroundColor(Theme.textMuted)
                LazyVGrid(columns: [GridItem(.flexible(), spacing: 8), GridItem(.flexible(), spacing: 8)], spacing: 8) {
                    ForEach(ReminderType.allCases) { t in
                        Button { type = t } label: {
                            HStack(spacing: 6) {
                                Image(systemName: t.icon).font(.system(size: 12, weight: .bold))
                                Text(t.rawValue).font(FStallFont.headline(12)).lineLimit(1).minimumScaleFactor(0.7)
                            }
                            .foregroundColor(type == t ? .white : Theme.textSecondary)
                            .frame(maxWidth: .infinity).padding(.vertical, 10)
                            .background(RoundedRectangle(cornerRadius: 11).fill(type == t ? t.tint : Theme.card))
                            .overlay(RoundedRectangle(cornerRadius: 11).stroke(type == t ? t.tint : Theme.cardBorder, lineWidth: type == t ? 2 : 1))
                        }.buttonStyle(.plain)
                    }
                }
            }

            DatePicker("When", selection: $when, displayedComponents: [.date, .hourAndMinute])
                .font(FStallFont.headline(14)).accentColor(Theme.primary)
                .padding(14).background(RoundedRectangle(cornerRadius: 14).fill(Theme.card))
                .overlay(RoundedRectangle(cornerRadius: 14).stroke(Theme.cardBorder, lineWidth: 1))

            FSTextField(title: "Stall / Product", text: $target, icon: "storefront.fill", placeholder: store.stalls.first?.title ?? "Stall")
            LabeledPicker(title: "Repeat", selection: $repeats, options: RepeatRule.allCases) { $0.rawValue }

            VStack(spacing: 10) {
                Button { add() } label: { Text("Add Reminder") }.fsButton(.primary)
                HStack(spacing: 10) {
                    Button { add() } label: { Text("Keep Reminders") }.fsButton(.fresh)
                    Button { target = ""; toast.show("Cleared") } label: { Text("Clear Fields") }.fsButton(.secondary)
                }
                NavigationLink(destination: ReportsExportView()) {
                    ActionLabel(title: "Open Reports", icon: "doc.richtext.fill", kind: .action)
                }
            }

            if !store.reminders.isEmpty {
                SectionHeader(title: "Scheduled", icon: "bell.fill")
                ForEach(store.reminders) { r in reminderRow(r) }
            }
        }
        .navigationTitle("Reminders")
        .onAppear { refreshAuth(); if target.isEmpty { target = store.stalls.first?.title ?? "" } }
    }

    private func reminderRow(_ r: StallReminder) -> some View {
        Card {
            HStack(spacing: 12) {
                Image(systemName: r.type.icon).foregroundColor(r.type.tint).frame(width: 24)
                VStack(alignment: .leading, spacing: 2) {
                    Text(r.type.rawValue).font(FStallFont.headline(14)).foregroundColor(Theme.textPrimary)
                    Text("\(dateTimeStr(r.date)) · \(r.repeats.rawValue)\(r.target.isEmpty ? "" : " · \(r.target)")")
                        .font(FStallFont.body(11)).foregroundColor(Theme.textSecondary)
                }
                Spacer()
                Toggle("", isOn: Binding(get: { r.enabled }, set: { _ in store.toggleReminder(r) }))
                    .labelsHidden().toggleStyle(SwitchToggleStyle(tint: Theme.fresh))
                Button { store.deleteReminder(r) } label: { Image(systemName: "trash").foregroundColor(Theme.danger) }
            }
        }
    }

    private func add() {
        NotificationManager.shared.requestAuthorization { granted in
            if granted { refreshAuth() }
        }
        let r = StallReminder(type: type, date: when, repeats: repeats, target: target)
        store.addReminder(r)
        toast.show("Reminder scheduled")
    }
    private func refreshAuth() {
        NotificationManager.shared.authorizationStatus { status in
            switch status {
            case .authorized, .provisional, .ephemeral: authStatus = "Authorized"
            case .denied: authStatus = "Denied"
            case .notDetermined: authStatus = "Not set"
            @unknown default: authStatus = "Unknown"
            }
        }
    }
}
