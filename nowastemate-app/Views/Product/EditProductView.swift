//
//  EditProductView.swift
//  nowastemate-app
//
//  Created by Julius Nillo on 2026-09-08.
//

import SwiftUI
import FirebaseAuth

// Going to be the same format as the AddProductView
// Need to add a Navigation Link from the AddProductView so that each product can be edited and redirected here
// Reference: https://developer.apple.com/documentation/swiftui/state
// https://medium.com/@eyupcimen/state-is-now-a-macro-in-xcode-27-heres-why-it-matters-b42c219aade6

struct EditProductView: View {
    
    @EnvironmentObject var authVM: AuthViewModel
    @EnvironmentObject var productVM: ProductViewModel
    @Environment(\.dismiss) var dismiss

    var product: Product
    
    // https://www.hackingwithswift.com/books/ios-swiftui/validating-and-disabling-forms
    var isFormValid: Bool {
        !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    @State private var name: String
    @State private var quantity: Int
    @State private var category: ProductCategory
    @State private var expiryDate = Date()
    @State private var showDatePicker = false
    @State private var notifyDaily: Bool
    @State private var notifyNearExpiry: Bool

    @FocusState private var nameIsFocused: Bool
    @State private var matchedTypeKey: String?
    @State private var matchedName: String
    
    init(product: Product) {
        self.product = product
        _name = State(initialValue: product.name)
        _quantity = State(initialValue: product.quantity)
        _category = State(initialValue: product.category ?? .other)
        if let dateExpiration = product.dateExpiration,
               let parsedDate = ISO8601DateFormatter().date(from: dateExpiration) {
                _expiryDate = State(initialValue: parsedDate)
        } else {
            _expiryDate = State(initialValue: Date())
        }
        _notifyDaily = State(initialValue: product.notifyDaily ?? false)
        _notifyNearExpiry = State(initialValue: product.notifyNearExpiry ?? false)
        _matchedTypeKey = State(initialValue: product.productType)
        _matchedName = State(initialValue: product.name)
    }
    
    // going to take the AddProductView code and see if it works
    var body: some View {
        ZStack {
            MeshBackground(palette: .product)
                .ignoresSafeArea()
            
            ScrollView {
                VStack(spacing: 20) {
                    
                    Spacer()
                    
                    Text("Edit Item Details Below")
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
                                if name != matchedName {
                                    matchedTypeKey = nil
                                }
                            }
                            .padding()
                            .background(.fill.tertiary)
                            .cornerRadius(12)

                        if nameIsFocused {
                            ZStack {
                                // Keeps the row height while there's nothing to suggest
                                Button("Suggestion") {}
                                    .buttonStyle(.glass)
                                    .hidden()

                                nameSuggestions
                            }
                            .frame(maxWidth: .infinity)
                            .transition(.opacity)
                        }
                    }.padding(8)
                    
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
                    
                                        
                    Text("Category of Product")
                        .fontWeight(.bold)
                        .foregroundStyle(.primary)
                    Picker("Category", selection: $category) {
                        ForEach(ProductCategory.allCases, id: \.self) { category in
                            Text(category.rawValue.capitalized)
                        }
                    }
                    .pickerStyle(.menu)
                    .tint(.primary)
                    
                    if category != .produce {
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
                    
                    if category != .produce {
                        Text("Expiry Date").fontWeight(.bold)
                            .foregroundStyle(.primary)
                        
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
                                                showDatePicker = false
                                            }
                                        }
                                    }
                            }
                        }
                        Text("Expires: \(expiryDate.formatted(date: .abbreviated, time: .omitted))")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(.primary)
                    }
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
                    
                    if let error = productVM.errorMessage {
                        Text(error)
                            .font(.footnote)
                            .foregroundStyle(.red)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(.horizontal)
                    }
                    
                    HStack(spacing: 12) {
                        Button(productVM.isSavingProduct ? "Saving..." : "Edit Product") {
                            guard let user = authVM.user, isFormValid else { return }

                            var updatedProduct = product
                            updatedProduct.name = name.trimmingCharacters(in: .whitespacesAndNewlines)
                            updatedProduct.quantity = quantity
                            updatedProduct.category = category
                            if category != .produce {
                                updatedProduct.dateExpiration = ISO8601DateFormatter().string(from: expiryDate)
                            }
                            if category == .produce {
                                updatedProduct.notifyNearExpiry = false
                            } else {
                                updatedProduct.notifyNearExpiry = notifyNearExpiry
                            }
                            updatedProduct.notifyDaily = notifyDaily

                            productVM.editProduct(for: user, product: updatedProduct) {
                                dismiss()
                            }
                        }
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(Color("ProductListButton"))
                        .foregroundStyle(.white)
                        .clipShape(Capsule())
                        .disabled(!isFormValid || productVM.isSavingProduct)
                        .opacity(isFormValid && !productVM.isSavingProduct ? 1 : 0.3)
                        
                    }
                    .padding(.horizontal)
                }
                .animation(.smooth, value: nameIsFocused)
            }
            .onAppear { productVM.errorMessage = nil }
        }
    }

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
        matchedName = pickedName
        name = pickedName
        matchedTypeKey = type.key
        category = type.category
        nameIsFocused = false
    }
}

#if DEBUG
#Preview(traits: .appEnvironment) {
    EditProductView(product: Product(id: "preview-1", name: "Tomatoes", quantity: 4,
                                     createdAt: "2026-09-15T00:00:00Z", category: .produce,
                                     productType: "tomato"))
}
#endif
