//
//  StallToolsView.swift
//  Farm Stall
//
//  Stall-tab tool screens: 02 Photo Markup, 09 Signage & Display,
//  12 Material List, 15 Cycle Board, 17 Records Signoff.
//

import SwiftUI

// MARK: - No-stall placeholder

private struct NeedStall: View {
    var body: some View {
        Card {
            VStack(spacing: 14) {
                EmptyStateView(icon: "storefront", title: "No stall yet",
                               message: "Create a stall first to use this tool.")
                NavigationLink(destination: StallSetupView(existing: nil)) {
                    ActionLabel(title: "New Stall Setup", icon: "plus.circle.fill", kind: .primary)
                }
            }
        }
    }
}

// MARK: - 02 Stall Photo Markup

struct StallMarkupView: View {
    @EnvironmentObject var store: DataStore
    @EnvironmentObject var toast: ToastCenter

    @State private var selectedID: UUID?
    @State private var stall = Stall(title: "")
    @State private var caption = ""
    @State private var severity = 3
    @State private var showPicker = false

    var body: some View {
        Screen {
            ScreenHero(title: "Photo Markup", subtitle: "Photo the stall, mark shelves & signage.",
                       icon: "photo.on.rectangle.angled", tint: Theme.action)

            if store.stalls.isEmpty {
                NeedStall()
            } else {
                StallPickerBar(selected: $selectedID)

                GeometryReader { geo in
                    ZStack {
                        if let data = stall.photoData, let ui = UIImage(data: data) {
                            Image(uiImage: ui).resizable().scaledToFill()
                                .frame(width: geo.size.width, height: 220).clipped()
                        } else {
                            ZStack {
                                Theme.bgSecondary
                                VStack(spacing: 8) {
                                    Image(systemName: "photo.badge.plus").font(.system(size: 34)).foregroundColor(Theme.primary)
                                    Text("Add a photo, then tap to drop pins")
                                        .font(FStallFont.body(13)).foregroundColor(Theme.textSecondary)
                                }
                            }
                        }
                        ForEach(stall.markups) { pin in
                            pinView(pin)
                                .position(x: pin.x * geo.size.width, y: pin.y * 220)
                        }
                    }
                    .frame(width: geo.size.width, height: 220)
                    .clipShape(RoundedRectangle(cornerRadius: 16))
                    .overlay(RoundedRectangle(cornerRadius: 16).stroke(Theme.cardBorder, lineWidth: 1))
                    .gesture(
                        DragGesture(minimumDistance: 0).onEnded { v in
                            let rx = min(1, max(0, v.location.x / geo.size.width))
                            let ry = min(1, max(0, v.location.y / 220))
                            addPin(rx: Double(rx), ry: Double(ry))
                        }
                    )
                }
                .frame(height: 220)

                Button { showPicker = true } label: {
                    Label("Add Photo", systemImage: "camera.fill")
                }.fsButton(.secondary)

                FSTextField(title: "Caption", text: $caption, icon: "text.bubble.fill", placeholder: "e.g. Egg shelf")
                VStack(alignment: .leading, spacing: 6) {
                    Text("SEVERITY  ·  \(severity)").font(FStallFont.headline(11)).foregroundColor(Theme.textMuted)
                    HStack(spacing: 8) {
                        ForEach(1...5, id: \.self) { i in
                            Button { severity = i } label: {
                                Image(systemName: i <= severity ? "circle.fill" : "circle")
                                    .foregroundColor(severityColor(i)).font(.system(size: 22))
                            }
                        }
                    }
                }

                if !stall.markups.isEmpty {
                    SectionHeader(title: "Pins", icon: "mappin")
                    ForEach(stall.markups) { pin in
                        HStack(spacing: 10) {
                            Circle().fill(Color(hexString: pin.color)).frame(width: 12, height: 12)
                            Text(pin.caption).font(FStallFont.headline(14)).foregroundColor(Theme.textPrimary)
                            Spacer()
                            Text("Sev \(pin.severity)").font(FStallFont.body(12)).foregroundColor(Theme.textSecondary)
                            Button { removePin(pin) } label: { Image(systemName: "trash").foregroundColor(Theme.danger) }
                        }
                        .padding(12)
                        .background(RoundedRectangle(cornerRadius: 12).fill(Theme.card))
                        .overlay(RoundedRectangle(cornerRadius: 12).stroke(Theme.cardBorder, lineWidth: 1))
                    }
                }

                VStack(spacing: 10) {
                    Button { save("Markup pinned") } label: { Text("Pin Markup") }.fsButton(.primary)
                    HStack(spacing: 10) {
                        Button { save("Markup saved") } label: { Text("Keep Markup") }.fsButton(.fresh)
                        Button { stall.markups.removeAll(); caption = ""; toast.show("Cleared") } label: { Text("Clear Fields") }.fsButton(.secondary)
                    }
                    NavigationLink(destination: ProductListView()) {
                        ActionLabel(title: "Open Product List", icon: "list.bullet", kind: .action)
                    }
                }
            }
        }
        .navigationTitle("Photo Markup")
        .onAppear(perform: reload)
        .onChange(of: selectedID) { _ in reload() }
        .sheet(isPresented: $showPicker) {
            ImagePicker { img in
                if let data = img.jpegData(compressionQuality: 0.6) {
                    stall.photoData = data
                    store.updateStall(stall)
                }
            }
        }
    }

    private func pinView(_ pin: MarkupPin) -> some View {
        ZStack {
            Circle().fill(Color(hexString: pin.color).opacity(0.3)).frame(width: 30, height: 30)
            Circle().fill(Color(hexString: pin.color)).frame(width: 16, height: 16)
                .overlay(Circle().stroke(.white, lineWidth: 2))
        }
    }
    private func severityColor(_ s: Int) -> Color {
        switch s { case 1,2: return Theme.fresh; case 3: return Theme.warn; default: return Theme.danger }
    }
    private func addPin(rx: Double, ry: Double) {
        let cap = caption.isEmpty ? "Pin \(stall.markups.count + 1)" : caption
        let hex = severity <= 2 ? "5FA84A" : (severity == 3 ? "E0982A" : "E5484D")
        stall.markups.append(MarkupPin(x: rx, y: ry, caption: cap, severity: severity, color: hex))
        store.updateStall(stall)
        toast.show("Pin added")
    }
    private func removePin(_ pin: MarkupPin) {
        stall.markups.removeAll { $0.id == pin.id }; store.updateStall(stall)
    }
    private func reload() {
        if selectedID == nil { selectedID = store.stalls.first?.id }
        stall = store.stall(selectedID) ?? store.stalls.first ?? Stall(title: "")
    }
    private func save(_ msg: String) { store.updateStall(stall); toast.show(msg) }
}

// MARK: - 09 Signage & Display

struct SignageDisplayView: View {
    @EnvironmentObject var store: DataStore
    @EnvironmentObject var toast: ToastCenter
    @State private var selectedID: UUID?
    @State private var stall = Stall(title: "")

    var body: some View {
        Screen {
            ScreenHero(title: "Signage & Display", subtitle: "Sign and display the stall well.",
                       icon: "tag.fill", tint: Theme.price)
            if store.stalls.isEmpty { NeedStall() } else {
                StallPickerBar(selected: $selectedID)
                FSTextField(title: "Price Signs", text: $stall.priceSigns, icon: "tag.fill")
                FSTextEditor(title: "Info Board", text: $stall.infoBoard)
                FSTextEditor(title: "Presentation", text: $stall.presentation)
                FSTextField(title: "Theft Note", text: $stall.theftNote, icon: "lock.shield.fill")

                VStack(spacing: 10) {
                    Button { save("Display set") } label: { Text("Set Display") }.fsButton(.primary)
                    HStack(spacing: 10) {
                        Button { save("Display saved") } label: { Text("Keep Display") }.fsButton(.fresh)
                        Button { clear() } label: { Text("Clear Fields") }.fsButton(.secondary)
                    }
                    NavigationLink(destination: SeasonalView()) {
                        ActionLabel(title: "Open Seasonal Availability", icon: "sun.max.fill", kind: .action)
                    }
                }
            }
        }
        .navigationTitle("Signage & Display")
        .onAppear(perform: reload)
        .onChange(of: selectedID) { _ in reload() }
    }
    private func reload() {
        if selectedID == nil { selectedID = store.stalls.first?.id }
        stall = store.stall(selectedID) ?? store.stalls.first ?? Stall(title: "")
    }
    private func save(_ m: String) { store.updateStall(stall); toast.show(m) }
    private func clear() { stall.priceSigns = ""; stall.infoBoard = ""; stall.presentation = ""; stall.theftNote = ""; toast.show("Cleared") }
}

// MARK: - 12 Material List

struct MaterialListView: View {
    @EnvironmentObject var store: DataStore
    @EnvironmentObject var toast: ToastCenter
    @State private var selectedID: UUID?
    @State private var stall = Stall(title: "")

    private var missing: [String] {
        var m: [String] = []
        if !stall.shelving { m.append("Shelving / stand") }
        if !stall.boxesTrays { m.append("Boxes & trays") }
        if !stall.signs { m.append("Signs & tags") }
        if !stall.cashBox { m.append("Cash / honesty box") }
        return m
    }

    var body: some View {
        Screen {
            ScreenHero(title: "Material List", subtitle: "Full stall kit list.",
                       icon: "shippingbox.and.arrow.backward.fill", tint: Theme.fresh)
            if store.stalls.isEmpty { NeedStall() } else {
                StallPickerBar(selected: $selectedID)
                Card {
                    VStack(spacing: 12) {
                        kitToggle("Shelving / stand", "square.stack.3d.up.fill", $stall.shelving)
                        kitToggle("Boxes & trays", "tray.2.fill", $stall.boxesTrays)
                        kitToggle("Signs & price tags", "tag.fill", $stall.signs)
                        kitToggle("Cash / honesty box", "shippingbox.fill", $stall.cashBox)
                    }
                }
                Card {
                    VStack(alignment: .leading, spacing: 8) {
                        Text(missing.isEmpty ? "KIT COMPLETE" : "STILL TO BUY")
                            .font(FStallFont.headline(11)).foregroundColor(missing.isEmpty ? Theme.fresh : Theme.warn)
                        if missing.isEmpty {
                            Label("Everything checked off", systemImage: "checkmark.seal.fill")
                                .font(FStallFont.headline(14)).foregroundColor(Theme.fresh)
                        } else {
                            ForEach(missing, id: \.self) { m in
                                Label(m, systemImage: "circle").font(FStallFont.body(14)).foregroundColor(Theme.textPrimary)
                            }
                        }
                    }
                }
                VStack(spacing: 10) {
                    Button { save("List built") } label: { Text("Build List") }.fsButton(.primary)
                    HStack(spacing: 10) {
                        Button { save("List saved") } label: { Text("Keep List") }.fsButton(.fresh)
                        Button { clear() } label: { Text("Clear Fields") }.fsButton(.secondary)
                    }
                    NavigationLink(destination: CostMarginView()) {
                        ActionLabel(title: "Open Cost & Margin", icon: "percent", kind: .action)
                    }
                }
            }
        }
        .navigationTitle("Material List")
        .onAppear(perform: reload)
        .onChange(of: selectedID) { _ in reload() }
    }
    private func kitToggle(_ title: String, _ icon: String, _ binding: Binding<Bool>) -> some View {
        Toggle(isOn: binding) {
            Label(title, systemImage: icon).font(FStallFont.headline(14)).foregroundColor(Theme.textPrimary)
        }.toggleStyle(SwitchToggleStyle(tint: Theme.fresh))
    }
    private func reload() {
        if selectedID == nil { selectedID = store.stalls.first?.id }
        stall = store.stall(selectedID) ?? store.stalls.first ?? Stall(title: "")
    }
    private func save(_ m: String) { store.updateStall(stall); toast.show(m) }
    private func clear() { stall.shelving = false; stall.boxesTrays = false; stall.signs = false; stall.cashBox = false; toast.show("Cleared") }
}

// MARK: - 15 Cycle Board

struct CycleBoardView: View {
    @EnvironmentObject var store: DataStore
    @EnvironmentObject var toast: ToastCenter
    @State private var selectedID: UUID?
    @State private var plan = DayPlan()

    var body: some View {
        Screen {
            ScreenHero(title: "Cycle Board", subtitle: "See today's stock and restock.",
                       icon: "calendar.day.timeline.left", tint: Theme.primary)
            if store.stalls.isEmpty { NeedStall() } else {
                StallPickerBar(selected: $selectedID)

                Card {
                    VStack(alignment: .leading, spacing: 10) {
                        Text("TODAY").font(FStallFont.headline(11)).foregroundColor(Theme.textMuted)
                        HStack(spacing: 14) {
                            dayStat("\(store.lowStockProducts.count)", "to restock", Theme.warn)
                            dayStat("\(store.products.count)", "products", Theme.primary)
                            dayStat(store.money(store.expectedFromStock()), "expected", Theme.fresh)
                        }
                        if !store.lowStockProducts.isEmpty {
                            Divider().background(Theme.divider)
                            ForEach(store.lowStockProducts.prefix(4)) { p in
                                HStack {
                                    Image(systemName: "arrow.down.circle.fill").foregroundColor(Theme.warn)
                                    Text(p.name).font(FStallFont.body(13)).foregroundColor(Theme.textPrimary)
                                    Spacer()
                                    Text("\(trimmedNum(p.currentStock))/\(trimmedNum(p.parLevel))").font(FStallFont.mono(12)).foregroundColor(Theme.textSecondary)
                                }
                            }
                        }
                    }
                }

                FSTextField(title: "Today", text: $plan.todayNote, icon: "sun.max.fill")
                FSTextField(title: "Restock", text: $plan.restockNote, icon: "tray.and.arrow.down.fill")
                FSTextField(title: "Reconcile", text: $plan.reconcileNote, icon: "banknote.fill")
                FSTextEditor(title: "Notes", text: $plan.extraNote, minHeight: 70)

                VStack(spacing: 10) {
                    Button { build() } label: { Text("Build Day") }.fsButton(.primary)
                    HStack(spacing: 10) {
                        Button { build() } label: { Text("Keep Day") }.fsButton(.fresh)
                        Button { clear() } label: { Text("Clear Fields") }.fsButton(.secondary)
                    }
                    NavigationLink(destination: RemindersCenterView()) {
                        ActionLabel(title: "Open Reminders", icon: "bell.fill", kind: .action)
                    }
                }

                if !store.dayPlans.isEmpty {
                    SectionHeader(title: "Recent Days", icon: "clock.arrow.circlepath")
                    ForEach(store.dayPlans.prefix(5)) { p in
                        Card {
                            HStack {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(p.todayNote.isEmpty ? "Day plan" : p.todayNote)
                                        .font(FStallFont.headline(14)).foregroundColor(Theme.textPrimary)
                                    Text(dateStr(p.date)).font(FStallFont.body(12)).foregroundColor(Theme.textSecondary)
                                }
                                Spacer()
                                Button { store.deleteDayPlan(p) } label: { Image(systemName: "trash").foregroundColor(Theme.danger) }
                            }
                        }
                    }
                }
            }
        }
        .navigationTitle("Cycle Board")
        .onAppear { if selectedID == nil { selectedID = store.stalls.first?.id }; plan.stallID = selectedID }
        .onChange(of: selectedID) { _ in plan.stallID = selectedID }
    }
    private func dayStat(_ v: String, _ l: String, _ c: Color) -> some View {
        VStack(spacing: 2) {
            Text(v).font(FStallFont.title(18)).foregroundColor(c).minimumScaleFactor(0.6).lineLimit(1)
            Text(l).font(FStallFont.body(11)).foregroundColor(Theme.textSecondary)
        }.frame(maxWidth: .infinity)
    }
    private func build() {
        plan.stallID = selectedID; plan.date = Date()
        store.addDayPlan(plan); toast.show("Day plan saved")
        plan = DayPlan(stallID: selectedID)
    }
    private func clear() { plan = DayPlan(stallID: selectedID); toast.show("Cleared") }
}

// MARK: - 17 Records Signoff

struct RecordsSignoffView: View {
    @EnvironmentObject var store: DataStore
    @EnvironmentObject var toast: ToastCenter
    @State private var reviewer = ""
    @State private var result = "Period OK"
    @State private var comment = ""
    @State private var date = Date()
    @State private var strokes: [SignatureStroke] = []

    private let results = ["Period OK", "Needs review", "Shortfall flagged"]

    var body: some View {
        Screen {
            ScreenHero(title: "Records Signoff", subtitle: "Record the period result and sign off.",
                       icon: "signature", tint: Theme.action)

            FSTextField(title: "Reviewer", text: $reviewer, icon: "person.fill", placeholder: "Your name")
            VStack(alignment: .leading, spacing: 6) {
                Text("RESULT").font(FStallFont.headline(11)).foregroundColor(Theme.textMuted)
                HStack(spacing: 8) {
                    ForEach(results, id: \.self) { r in
                        SelectableChip(title: r, isSelected: result == r,
                                       tint: r == "Period OK" ? Theme.fresh : (r == "Needs review" ? Theme.warn : Theme.danger)) { result = r }
                    }
                }
            }
            FSTextEditor(title: "Comment", text: $comment)
            DatePicker("Date", selection: $date, displayedComponents: .date)
                .font(FStallFont.headline(14)).accentColor(Theme.primary)
                .padding(14).background(RoundedRectangle(cornerRadius: 14).fill(Theme.card))
                .overlay(RoundedRectangle(cornerRadius: 14).stroke(Theme.cardBorder, lineWidth: 1))

            VStack(alignment: .leading, spacing: 6) {
                Text("SIGNATURE").font(FStallFont.headline(11)).foregroundColor(Theme.textMuted)
                SignaturePad(strokes: $strokes)
                Button { strokes.removeAll() } label: {
                    Label("Clear signature", systemImage: "eraser.fill").font(FStallFont.headline(12)).foregroundColor(Theme.textSecondary)
                }
            }

            VStack(spacing: 10) {
                Button { approve() } label: { Text("Approve Period") }.fsButton(.primary)
                HStack(spacing: 10) {
                    Button { approve() } label: { Text("Keep Record") }.fsButton(.fresh)
                    Button { clear() } label: { Text("Clear Fields") }.fsButton(.secondary)
                }
                NavigationLink(destination: ReportsExportView()) {
                    ActionLabel(title: "Open Reports", icon: "chart.bar.doc.horizontal.fill", kind: .action)
                }
            }

            if !store.signoffs.isEmpty {
                SectionHeader(title: "Past Sign-offs", icon: "checkmark.seal.fill")
                ForEach(store.signoffs.prefix(6)) { s in
                    Card {
                        HStack {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(s.result).font(FStallFont.headline(14)).foregroundColor(Theme.textPrimary)
                                Text("\(s.reviewer.isEmpty ? "—" : s.reviewer) · \(dateStr(s.date))")
                                    .font(FStallFont.body(12)).foregroundColor(Theme.textSecondary)
                            }
                            Spacer()
                            Button { store.deleteSignoff(s) } label: { Image(systemName: "trash").foregroundColor(Theme.danger) }
                        }
                    }
                }
            }
        }
        .navigationTitle("Records Signoff")
    }

    private func approve() {
        let stallTitle = store.stalls.first?.title ?? "Stall"
        let rec = SignoffRecord(stallTitle: stallTitle, reviewer: reviewer, result: result,
                                comment: comment, date: date, signature: strokes)
        store.addSignoff(rec); toast.show("Period signed off")
        clear()
    }
    private func clear() { reviewer = ""; comment = ""; result = "Period OK"; strokes.removeAll(); toast.show("Cleared") }
}

// MARK: - Signature pad

struct SignaturePad: View {
    @Binding var strokes: [SignatureStroke]
    @State private var current: [CGPoint] = []

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 14).fill(Color.white)
            Path { path in
                for s in strokes { addPath(&path, s.points.map { $0.cg }) }
                addPath(&path, current)
            }
            .stroke(Color(hex: 0x2A2114), style: StrokeStyle(lineWidth: 2.5, lineCap: .round, lineJoin: .round))
            if strokes.isEmpty && current.isEmpty {
                Text("Sign here").font(FStallFont.body(14)).foregroundColor(Color.gray.opacity(0.5))
            }
        }
        .frame(height: 150)
        .overlay(RoundedRectangle(cornerRadius: 14).stroke(Theme.cardBorder, lineWidth: 1))
        .gesture(
            DragGesture(minimumDistance: 0)
                .onChanged { v in current.append(v.location) }
                .onEnded { _ in
                    if !current.isEmpty { strokes.append(SignatureStroke(points: current.map(CGPointCodable.init))) }
                    current = []
                }
        )
    }
    private func addPath(_ path: inout Path, _ pts: [CGPoint]) {
        guard let first = pts.first else { return }
        path.move(to: first)
        for p in pts.dropFirst() { path.addLine(to: p) }
    }
}

// MARK: - Date helpers

func dateStr(_ d: Date) -> String {
    let f = DateFormatter(); f.dateStyle = .medium; return f.string(from: d)
}
func dateTimeStr(_ d: Date) -> String {
    let f = DateFormatter(); f.dateStyle = .medium; f.timeStyle = .short; return f.string(from: d)
}
