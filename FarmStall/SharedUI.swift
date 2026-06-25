//
//  SharedUI.swift
//  Farm Stall
//
//  Screen scaffold, reusable editors (product / sale), and UIKit bridges
//  (image picker, share sheet, PDF builder).
//

import SwiftUI
import UIKit

// MARK: - Screen scaffold

struct Screen<C: View>: View {
    let spacing: CGFloat
    let content: C
    init(spacing: CGFloat = 16, @ViewBuilder content: () -> C) {
        self.spacing = spacing
        self.content = content()
    }
    var body: some View {
        ZStack {
            ScreenBackground()
            ScrollView(showsIndicators: false) {
                VStack(spacing: spacing) { content }
                    .padding(16)
                    .padding(.bottom, 104)
            }
        }
        .navigationBarTitleDisplayMode(.inline)
    }
}

// MARK: - Product editor

struct ProductEditorView: View {
    @EnvironmentObject var store: DataStore
    @EnvironmentObject var toast: ToastCenter
    @Environment(\.presentationMode) private var presentation
    @AppStorage("currency") private var currency = "$"

    @State var product: Product
    let isNew: Bool

    var body: some View {
        NavigationView {
            Screen {
                FSTextField(title: "Product", text: $product.name, icon: "tag.fill", placeholder: "e.g. Free-Range Eggs")
                LabeledPicker(title: "Category", selection: $product.category,
                              options: ProductCategory.allCases) { $0.rawValue }
                LabeledPicker(title: "Unit", selection: $product.unit,
                              options: ProductUnit.allCases) { $0.rawValue }

                Card {
                    VStack(spacing: 14) {
                        Toggle(isOn: $product.seasonal) {
                            Label("Seasonal product", systemImage: "sun.max.fill")
                                .font(FStallFont.headline(14)).foregroundColor(Theme.textPrimary)
                        }.toggleStyle(SwitchToggleStyle(tint: Theme.fresh))
                        if product.seasonal {
                            Toggle(isOn: $product.inSeason) {
                                Label("In season now", systemImage: "leaf.fill")
                                    .font(FStallFont.headline(14)).foregroundColor(Theme.textPrimary)
                            }.toggleStyle(SwitchToggleStyle(tint: Theme.fresh))
                        }
                        Toggle(isOn: $product.lowAlert) {
                            Label("Low-stock alert", systemImage: "exclamationmark.triangle.fill")
                                .font(FStallFont.headline(14)).foregroundColor(Theme.textPrimary)
                        }.toggleStyle(SwitchToggleStyle(tint: Theme.warn))
                    }
                }

                SectionHeader(title: "Pricing", icon: "tag.fill", accent: Theme.price)
                HStack(spacing: 12) {
                    FSNumberField(title: "Price", value: $product.price, prefix: currency)
                    FSNumberField(title: "Cost", value: $product.cost, prefix: currency)
                }
                LabeledPicker(title: "Rounding", selection: $product.rounding,
                              options: RoundingMode.allCases) { $0.rawValue }
                HStack {
                    Text("Box price").font(FStallFont.body(13)).foregroundColor(Theme.textSecondary)
                    Spacer()
                    Text(store.money(product.effectivePrice)).font(FStallFont.title(18)).foregroundColor(Theme.price)
                }
                FSTextField(title: "Offer", text: $product.offer, icon: "rosette", placeholder: "e.g. 2 for 5")
                FSTextField(title: "Signage", text: $product.signage, icon: "signpost.right.fill")

                SectionHeader(title: "Stock", icon: "shippingbox.fill")
                HStack(spacing: 12) {
                    FSNumberField(title: "Current Stock", value: $product.currentStock, icon: "shippingbox.fill")
                    FSNumberField(title: "Par Level", value: $product.parLevel, icon: "arrow.down.to.line")
                }
                FSTextEditor(title: "Notes", text: $product.notes)
            }
            .navigationTitle(isNew ? "New Product" : "Edit Product")
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") { presentation.wrappedValue.dismiss() }
                        .foregroundColor(Theme.textSecondary)
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Save") { save() }
                        .font(FStallFont.headline(16)).foregroundColor(Theme.primary)
                        .disabled(product.name.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
        }
        .navigationViewStyle(StackNavigationViewStyle())
    }

    private func save() {
        product.updated = Date()
        if isNew { store.addProduct(product) } else { store.updateProduct(product) }
        toast.show(isNew ? "Product added" : "Product saved")
        presentation.wrappedValue.dismiss()
    }
}

// MARK: - Sale editor

struct SaleEditorView: View {
    @EnvironmentObject var store: DataStore
    @EnvironmentObject var toast: ToastCenter
    @Environment(\.presentationMode) private var presentation
    var stallID: UUID?

    @State private var qty: [UUID: Double] = [:]
    @State private var date = Date()
    @State private var note = ""

    private var total: Double {
        store.products.reduce(0) { acc, p in acc + (qty[p.id] ?? 0) * p.effectivePrice }
    }
    private var count: Double { qty.values.reduce(0, +) }

    var body: some View {
        NavigationView {
            Screen {
                Card {
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Daily Takings").font(FStallFont.body(12)).foregroundColor(Theme.textSecondary)
                            Text(store.money(total)).font(FStallFont.display(26)).foregroundColor(Theme.fresh)
                        }
                        Spacer()
                        VStack(alignment: .trailing, spacing: 2) {
                            Text("Items").font(FStallFont.body(12)).foregroundColor(Theme.textSecondary)
                            Text(trimmedNum(count)).font(FStallFont.title(22)).foregroundColor(Theme.primary)
                        }
                    }
                }

                DatePicker("Date", selection: $date, displayedComponents: .date)
                    .font(FStallFont.headline(14)).accentColor(Theme.primary)
                    .padding(14)
                    .background(RoundedRectangle(cornerRadius: 14).fill(Theme.card))
                    .overlay(RoundedRectangle(cornerRadius: 14).stroke(Theme.cardBorder, lineWidth: 1))

                SectionHeader(title: "Items Sold", icon: "basket.fill")
                if store.products.isEmpty {
                    EmptyStateView(icon: "shippingbox", title: "No products",
                                   message: "Add products before logging sales.")
                } else {
                    ForEach(store.products) { p in
                        saleRow(p)
                    }
                }
                FSTextField(title: "Note", text: $note, icon: "note.text")
            }
            .navigationTitle("Log Sales")
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") { presentation.wrappedValue.dismiss() }.foregroundColor(Theme.textSecondary)
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Save") { save() }.font(FStallFont.headline(16)).foregroundColor(Theme.primary)
                        .disabled(count <= 0)
                }
            }
        }
        .navigationViewStyle(StackNavigationViewStyle())
    }

    private func saleRow(_ p: Product) -> some View {
        let q = qty[p.id] ?? 0
        return HStack(spacing: 12) {
            Image(systemName: p.category.icon).foregroundColor(p.category.tint).frame(width: 24)
            VStack(alignment: .leading, spacing: 1) {
                Text(p.name).font(FStallFont.headline(15)).foregroundColor(Theme.textPrimary)
                Text("\(store.money(p.effectivePrice)) · \(p.unit.rawValue)")
                    .font(FStallFont.body(12)).foregroundColor(Theme.textSecondary)
            }
            Spacer()
            Stepper(value: Binding(
                get: { qty[p.id] ?? 0 },
                set: { qty[p.id] = max(0, $0) }), in: 0...999) {
                Text(trimmedNum(q)).font(FStallFont.title(16)).foregroundColor(q > 0 ? Theme.fresh : Theme.textMuted)
                    .frame(minWidth: 28)
            }
            .labelsHidden().fixedSize()
        }
        .padding(12)
        .background(RoundedRectangle(cornerRadius: 14).fill(Theme.card))
        .overlay(RoundedRectangle(cornerRadius: 14).stroke(q > 0 ? Theme.fresh : Theme.cardBorder, lineWidth: q > 0 ? 1.5 : 1))
    }

    private func save() {
        let lines = store.products.compactMap { p -> SaleLine? in
            let q = qty[p.id] ?? 0
            guard q > 0 else { return nil }
            return SaleLine(productID: p.id, qty: q, unitPrice: p.effectivePrice)
        }
        guard !lines.isEmpty else { return }
        store.addSale(SaleEntry(stallID: stallID, date: date, lines: lines, note: note))
        toast.show("Sale logged")
        presentation.wrappedValue.dismiss()
    }
}

// MARK: - Number helpers

func trimmedNum(_ v: Double) -> String {
    if v == v.rounded() { return String(Int(v)) }
    return String(format: "%.1f", v)
}

// MARK: - Image picker

struct ImagePicker: UIViewControllerRepresentable {
    var onPick: (UIImage) -> Void
    @Environment(\.presentationMode) private var presentation

    func makeCoordinator() -> Coordinator { Coordinator(self) }
    func makeUIViewController(context: Context) -> UIImagePickerController {
        let picker = UIImagePickerController()
        picker.delegate = context.coordinator
        picker.sourceType = .photoLibrary
        return picker
    }
    func updateUIViewController(_ uiViewController: UIImagePickerController, context: Context) {}

    final class Coordinator: NSObject, UINavigationControllerDelegate, UIImagePickerControllerDelegate {
        let parent: ImagePicker
        init(_ parent: ImagePicker) { self.parent = parent }
        func imagePickerController(_ picker: UIImagePickerController,
                                   didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey : Any]) {
            if let img = info[.originalImage] as? UIImage { parent.onPick(img) }
            parent.presentation.wrappedValue.dismiss()
        }
        func imagePickerControllerDidCancel(_ picker: UIImagePickerController) {
            parent.presentation.wrappedValue.dismiss()
        }
    }
}

// MARK: - Share sheet

struct ShareSheet: UIViewControllerRepresentable {
    let items: [Any]
    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: items, applicationActivities: nil)
    }
    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {}
}
