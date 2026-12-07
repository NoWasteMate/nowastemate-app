//
//  AddProductView.swift
//  nowastemate-app
//
//  Created by Julius Nillo on 2025-12-08.
//


//references:
// to show how to use date picker - https://www.youtube.com/watch?v=9UovPNh4Csw

import SwiftUI

struct AddProductView: View {
    @EnvironmentObject var authVM: AuthViewModel
    @EnvironmentObject var productVM: ProductViewModel
    @EnvironmentObject var analyticsVM: AnalyticsViewModel
    
    // nil for the manual Add button, set by a barcode scan OR photo classification to fill in the form
    var prefill: Product? = nil
    
    // https://www.hackingwithswift.com/books/ios-swiftui/validating-and-disabling-forms
    var isFormValid: Bool {
        !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }
    
    @State private var name = ""
    @State private var quantity = 1
    @State private var category: ProductCategory = .other
    @State private var expiryDate = Calendar.current.date(byAdding: .day, value: 7, to:Date()) ?? Date()
    @State private var showDatePicker = false
    
    // onAppear fires again when navigating back this stops it wiping the user's edits
    @State private var hasAppliedPrefill = false
    
    @State private var showExpiryScanner = false
    @State private var isExpiryScanned = false
    
    @State private var notifyNearExpiry: Bool = true
    @State private var notifyDaily: Bool = true

    // Suggestions only show while typing and dissapear once they are picked
    // https://www.hackingwithswift.com/quick-start/swiftui/how-to-dismiss-the-keyboard-for-a-textfield
    @FocusState private var nameIsFocused: Bool

    @State private var matchedTypeKey: String?
    @State private var lastResolvedName = ""
    @State private var productInsight: ProductInsight?
    
    @Environment(\.dismiss) private var dismiss

    private let resolveDelayMilliseconds = 500
    // Single letters rarely match a real product type
    private let minNameLengthForResolve = 2

    private var trimmedName: String {
        name.trimmingCharacters(in: .whitespacesAndNewlines)
    }
    
    // true when the typed or scanned product is produce, so the expiry date controls are hidden
    private var isProduce: Bool {
        category == .produce || productVM.findProductType(for: matchedTypeKey ?? "")?.category == .produce
    }
    
    var body: some View {
        ZStack {
            MeshBackground(palette: .product)
                .ignoresSafeArea()

            ScrollView {
                VStack(spacing: 20) {
                    
                    Spacer()
                    
                    Text("Enter Item Details Below")
                        .font(.title.bold())
                        .foregroundStyle(.primary)
                        .multilineTextAlignment(.center)
                    
                    
                    Text("Name of Product")
                        .fontWeight(.bold)
                        .foregroundStyle(.primary)
                    VStack(alignment: .leading, spacing: 8) {
                        TextField("example: Apples", text: $name)
                            .focused($nameIsFocused)
                            .onChange(of: name) { _, _ in
                                if trimmedName != lastResolvedName {
                                    matchedTypeKey = nil
                                    lastResolvedName = ""
                                }
                            }
                            .onSubmit {
                                resolveProductType()
                            }
                            .onChange(of: nameIsFocused) { _, isFocused in
                                if !isFocused {
                                    resolveProductType()
                                }
                            }
                            .padding()
                            .background(.fill.tertiary)
                            .cornerRadius(12)

                        // Hidden for now
//                        if let key = matchedTypeKey {
//                            Text("Counts as: \(productVM.productTypeName(for: key))")
//                                .font(.footnote)
//                                .foregroundStyle(.white.opacity(0.8))
//                                .padding(.horizontal, 4)
//                        }

                        // Only while typing so there's no empty gap under the name the rest of the time
                        if nameIsFocused {
                            ZStack {
                                // Invisible pill that keeps one row of space, so the fields below don't jump
                                // A real pill instead of a fixed height, so it still matches with larger text sizes
                                // https://developer.apple.com/documentation/swiftui/view/hidden()
                                Button("Suggestion") {}
                                    .buttonStyle(.glass)
                                    .hidden()

                                nameSuggestions
                            }
                            .frame(maxWidth: .infinity)
                            .transition(.opacity)
                        }
                    }.padding(8)


                    if let productInsight {
                        ProductInsightCard(productInsight: productInsight, notifyDaily: $notifyDaily)
                            .transition(.opacity)
                    }
                    //run check to get the product type
                    if let productTypeCard = productVM.findProductType(for: matchedTypeKey ?? "") {
                        //check the object found and only generate the view if guidance exists, since this is only produce scoped
                        if (productTypeCard.pantryGuidance != nil || productTypeCard.fridgeGuidance != nil){
                            GuidanceCardView(productType: productTypeCard)
                        }
                    }

                    Text("Quantity of Product")
                        .fontWeight(.bold)
                        .foregroundStyle(.primary)
                    HStack(spacing: 20) {
                        Button { quantity -= 1 } label: {
                            Image(systemName: "minus")
                                .frame(width: 44, height: 44)
                        }
                        .disabled(quantity <= 1)
                        .opacity(quantity <= 1 ? 0.3 : 1)
                        .accessibilityLabel("Decrease quantity")

                        Text("\(quantity)")
                            .font(.title2.bold())
                            .monospacedDigit()
                            .frame(minWidth: 40)
                            .contentTransition(.numericText())

                        Button { quantity += 1 } label: {
                            Image(systemName: "plus")
                                .frame(width: 44, height: 44)
                        }
                        .accessibilityLabel("Increase quantity")
                    }
                    .font(.title3.weight(.semibold))
                    .padding(.horizontal, 8)
                    .background(.regularMaterial)
                    .foregroundStyle(.primary)
                    .clipShape(Capsule())
                    .animation(.snappy, value: quantity)
            
                    // Hidden for now because the backend sets the category from the Product Type on add, it can still be changed on edit
//                    Text("Category of Product")
//                        .fontWeight(.bold)
//                        .foregroundStyle(.white)
//                    Picker("Category", selection: $category) {
//                        ForEach(ProductCategory.allCases, id: \.self) { category in
//                            Text(category.rawValue.capitalized)
//                        }
//                    }
//                    .pickerStyle(.menu)
//                    .tint(.white)
                    
                    if !isProduce {
                        
                        VStack {
                            HStack{
                                Toggle("Remind Me Daily", isOn: $notifyDaily)
                                    .tint(.green)
                                    .foregroundStyle(Color.baseText)
                            
                            }
                            Divider()
                            HStack{
                                Toggle("Remind Me Near Expiry", isOn: $notifyNearExpiry)
                                    .tint(.green)
                                    .foregroundStyle(Color.baseText)
                            }
                        
                        }.frame(maxWidth: .infinity, alignment: .leading)
                            .padding(16)
                            .glassEffect(.regular, in: .rect(cornerRadius: 24))
                            .padding(.horizontal, 24)
                    } else {
                        HStack{
                            Toggle("Remind Me Daily", isOn: $notifyDaily)
                                .tint(.green)
                                .foregroundStyle(Color.baseText)
                        }.frame(maxWidth: .infinity, alignment: .leading)
                            .padding(16)
                            .glassEffect(.regular, in: .rect(cornerRadius: 24))
                            .padding(.horizontal, 24)
                    }
                    
                    
                    if !isProduce {
                        Text("Expiry Date").fontWeight(.bold)
                            .foregroundStyle(.primary)
                        
                        HStack {
                            Button("Pick Date", systemImage: "calendar") {
                                showDatePicker = true
                            }
                            .padding()
                            .background(.regularMaterial)
                            .foregroundStyle(.primary)
                            .clipShape(Capsule())
                            .sheet(isPresented: $showDatePicker) {
                                NavigationStack {
                                    DatePicker("Expiry Date", selection: $expiryDate, displayedComponents: .date)
                                        .datePickerStyle(.graphical)
                                        .padding()
                                        .navigationTitle("Expiry Date")
                                        .navigationBarTitleDisplayMode(.inline)
                                        .toolbar {
                                            ToolbarItem(placement: .confirmationAction) {
                                                Button("Done") {
                                                    isExpiryScanned = false
                                                    showDatePicker = false
                                                }
                                            }
                                        }
                                }
                            }
                            
                            Button("Scan Date", systemImage: "text.viewfinder") {
                                showExpiryScanner = true
                            }
                            .padding()
                            .background(.regularMaterial)
                            .foregroundStyle(.primary)
                            .clipShape(Capsule())
                            .fullScreenCover(isPresented: $showExpiryScanner) {
                                ExpiryScanView(onConfirm: applyScannedDate)
                            }
                            
                            
                        }
                        
                        Text("Expires: \(expiryDate.formatted(date: .abbreviated, time: .omitted))\(isExpiryScanned ? " · Scanned" : "")")
                        //Button to send the user inputted product to ProductViewModel
                        //                    Button("Save Product") {
                        //                        guard let user = authVM.user else { return }
                        //                        
                        //                        let userInputtedProduct = Product(name: name, quantity: quantity, createdAt: "", category: category)
                        //                        
                        //                        productVM.addProducts(for: user, product: userInputtedProduct)
                        //                    }
                        
                        //                    Text("Image").fontWeight(.bold)
                        //                        .foregroundStyle(.white)
                        //
                        //                    Button {
                        //                        // no photo coded in yet. Just UI preparation
                        //                    } label: {
                        //                        Label("Add Photo of Product", systemImage: "camera")
                        //                            .frame(maxWidth: .infinity)
                        //                    }
                        //                    .padding()
                        //                    .background(Color.white)
                        //                    .foregroundStyle(.black)
                        //                    .clipShape(Capsule())
                        //                    .padding(.horizontal)
                        //
                    }
                    if let error = productVM.errorMessage {
                        Text(error)
                            .font(.footnote)
                            .foregroundStyle(.red)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(.horizontal)
                    }
                    
                    Button("Save Product") {
                        guard let user = authVM.user, isFormValid else { return }

                        // Barcode tags only describe the scanned name so a renamed product should be matched by its new name instead
                        var categoryTags: [String]? = nil
                        if name == prefill?.name {
                            categoryTags = prefill?.categoryTags
                        }
                        //ensure we do not try to schedule if its produce
                        if isProduce {
                            notifyNearExpiry = false
                        }

                        let userInputtedProduct = Product(
                            name: trimmedName,
                            quantity: quantity,
                            createdAt: "",
                            dateExpiration: isProduce ? nil :  ISO8601DateFormatter().string(from: expiryDate),
                            category: category,
                            categoryTags: categoryTags,
                            notifyDaily: notifyDaily,
                            notifyNearExpiry: notifyNearExpiry,
                            productInsight: productInsight
                        )
                        
                        productVM.addProducts(for: user, product: userInputtedProduct) {
                            dismiss()
                        }
                    }
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(Color("ProductListButton"))
                    .foregroundStyle(.white)
                    .clipShape(Capsule())
                    .padding(.horizontal)
                    .disabled(!isFormValid || productVM.isSavingProduct)
                    .opacity(isFormValid && !productVM.isSavingProduct ? 1 : 0.3)
                }
                .animation(.easeInOut, value: productInsight?.insight)
                // Slides the fields below down and back up as the suggestion row opens and closes
                .animation(.smooth, value: nameIsFocused)
            }
            
        }
        .onAppear {
            productVM.errorMessage = nil
            guard let prefill, !hasAppliedPrefill else { return }
            hasAppliedPrefill = true
            name = prefill.name
            quantity = max(prefill.quantity, 1)
            category = prefill.category ?? .other
            expiryDate = prefill.expiryDate ?? Calendar.current.date(byAdding: .day, value: 7, to:Date()) ?? Date()
            if let prefillType = prefill.productType, !prefillType.isEmpty {
                matchedTypeKey = prefillType
                lastResolvedName = trimmedName
            }
        }
        // Runs for typing, picking a suggestion or scanning a barcode
        .onChange(of: matchedTypeKey) { _, newKey in
            productInsight = nil
            guard let user = authVM.user, let newKey else { return }

            analyticsVM.productInsight(for: user, productType: newKey) { insight in
                // the type changed while waiting so this answer is for the old one
                guard matchedTypeKey == newKey else { return }
                productInsight = insight
            }
            
            
            
        }
        // Cancels the previous wait whenever name changes, so only a pause in typing triggers a lookup
        // https://tanaschita.com/swiftui-responsive-race-free-debounce-search/
        .task(id: name) {
            do {
                try await Task.sleep(for: .milliseconds(resolveDelayMilliseconds))
            } catch {
                return
            }
            resolveProductType()
        }
    }

    // starts with 3 pills, then 2, then 1, so a long name drops a suggestion instead of being cut off with "..." or text wrapping
    // https://www.hackingwithswift.com/quick-start/swiftui/how-to-create-an-adaptive-layout-with-viewthatfits
    private var nameSuggestions: some View {
        let suggestions = productVM.suggestProductTypes(text: name)

        return ViewThatFits {
            SuggestionRow(types: Array(suggestions.prefix(3)), onPick: pick)
            SuggestionRow(types: Array(suggestions.prefix(2)), onPick: pick)
            SuggestionRow(types: Array(suggestions.prefix(1)), onPick: pick)
        }
    }

    private func pick(_ type: ProductType) {
        let pickedName = type.name.capitalized
        name = pickedName
        matchedTypeKey = type.key
        lastResolvedName = pickedName
        nameIsFocused = false
    }

    private func resolveProductType() {
        guard let user = authVM.user else { return }

        let lookupName = trimmedName
        guard lookupName.count >= minNameLengthForResolve else { return }
        guard lookupName != lastResolvedName else { return }

        var categoryTags: [String]? = nil
        if name == prefill?.name {
            categoryTags = prefill?.categoryTags
        }

        productVM.resolveProductType(for: user, name: lookupName, tags: categoryTags) { resolvedKey in
            guard trimmedName == lookupName else { return }
            lastResolvedName = lookupName
            if let key = resolvedKey, !key.isEmpty {
                matchedTypeKey = key
            } else {
                matchedTypeKey = nil
            }
        }
    }
    
    private func applyScannedDate(_ date: Date) {
        expiryDate = date
        isExpiryScanned = true
    }
}

struct SuggestionRow: View {
    var types: [ProductType]
    // https://swiftwithmajid.com/2019/11/06/the-power-of-closures-in-swiftui/
    var onPick: (ProductType) -> Void

    var body: some View {
        HStack {
            ForEach(types) { type in
                Button(type.name.capitalized) {
                    onPick(type)
                }
                .buttonStyle(.glass)
                .buttonBorderShape(.capsule)
            }
        }
    }
}

#if DEBUG
#Preview(traits: .appEnvironment) {
    AddProductView()
}
#endif
