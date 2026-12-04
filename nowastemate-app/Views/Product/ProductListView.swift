//
//  GroceryListView.swift
//  nowastemate-app
//
//  Created by Julius Nillo on 2025-11-12.
//

//References:
//https://stackoverflow.com/questions/64379096/how-to-handle-safe-area-space-in-swiftui-while-ignoring-it

//https://stackoverflow.com/questions/63270870/how-do-i-make-uiview-using-linear-gradient-in-swift
//https://developer.apple.com/documentation/SwiftUI/Divider

//Inspiration for adding and removing in the grocery list
//https://www.youtube.com/watch?v=2jFq5DasLsk

// reference for grouping by category: https://danielsaidi.com/blog/2023/04/01/group-and-sort-swift-collections-like-a-pro

// references for loading data with FireStore database: https://swiftwithmajid.com/2022/06/28/the-power-of-task-view-modifier-in-swiftui/#:~:text=struct%20ContentView%3A%20View%20,private%20var%20store%20%3D%20Store
// https://medium.com/@gitonly543/get-data-from-firestore-using-swiftui-38a8de4039d9


// refreshable (SwiftUI modifier that a spinner appears and code running)
// https://developer.apple.com/documentation/swiftui/view/refreshable(action:)
// https://www.hackingwithswift.com/quick-start/swiftui/how-to-enable-pull-to-refresh

import SwiftUI
import Foundation
import FirebaseAuth


struct ProductListView: View {
    @EnvironmentObject var authVM: AuthViewModel
    @EnvironmentObject var dataScannerVM: CameraViewModel
    @EnvironmentObject var productVM: ProductViewModel
    @EnvironmentObject var familyVM: FamilyViewModel
    @EnvironmentObject var analyticsVM: AnalyticsViewModel
    
    @State private var showScannedProduct = false
    @State private var showProduceClassification = false
    @State private var img = UIImage()
    @State private var showCamera = false
    @State private var prepPicture = false
    @State private var classifications: [String]? = nil
    @State private var showProduceAlert = false
    @State private var showTips = false
    
//     let groceryItems: [Product] = [
//        Product(
//            id: UUID().uuidString,
//            name: "Lettuce",
//            quantity: 2,
//            createdAt: "2025-11-29T18:45:00Z",
//            category: "vegetable"
//        ),
//        Product(
//            id: UUID().uuidString,
//            name: "Tomato",
//            quantity: 6,
//            createdAt: "2025-11-29T18:46:00Z",
//            category: "fruit"
//        ),
//        Product(
//            id: UUID().uuidString,
//            name: "Red Onion",
//            quantity: 3,
//            createdAt: "2025-11-29T18:47:00Z",
//            category: "vegetable"
//        )
//        ]
//    
    @State private var name: String = ""
    @State private var selectedIndex: Int = 0
    
    @State private var searchText = ""
    //@State private var selectedFilter = "Personal"
    
    @State private var showJoinFamilyPrompt = false
    @State private var showFamilyScreen = false
    
    // create dictionary - key = category, value = Product
    // switch between groceryItems if you want to modify the UI
//    private var groupedProducts: [String: [Product]] { Dictionary(grouping: groceryItems, by: { $0.category })}
    private var groupedProducts: [ProductCategory: [Product]] {
        let query = searchText.trimmingCharacters(in: .whitespaces)
        let items = query.isEmpty ? productVM.visibleProducts : productVM.visibleProducts.filter {
            $0.name.localizedCaseInsensitiveContains(query)
        }
        
        let sortedItems = items.sorted {
            $0.sortDate < $1.sortDate
        }
        
        return Dictionary(grouping: sortedItems, by: { $0.category ?? .other })
    }
    
    // array for storing total number of categories
    private var sortedCategories: [ProductCategory] {
        ProductCategory.allCases.filter { groupedProducts[$0] != nil }
    }
    
    var body: some View {
        NavigationStack{
            //Background Gradient
            ZStack {
                MeshBackground(palette: .product)
                    .ignoresSafeArea()
                
                Spacer()
                
                VStack {
                    
                }.padding(40)
                
               
                            
                VStack{
                    //Grocery List
                    HStack {
                        Text("Grocery List")
                            .font(.largeTitle).bold()
                            .foregroundColor(.primary)
                        
                        Spacer()
                    }
                    
                    //Filtering Section
                    HStack {
                        Image(systemName: "magnifyingglass")
                        TextField("Search Products", text: $searchText)
                    }
                    .padding(12)
                    .background(.fill.tertiary)
                    .clipShape(Capsule())

                    memberChips
    
                    // reference: https://developer.apple.com/documentation/swiftui/list
                    List {
                        ForEach(sortedCategories, id: \.self) { category in
                            if let items = groupedProducts[category] {
                                Section {
                                    ForEach(items) { product in
                                        ProductRowView(product: product)
                                    }
                                } header: {
                                    HStack {
                                        Text(category.rawValue.capitalized)
                                        Spacer()
                                        if isOftenWasted(items) {
                                            NavigationLink {
                                                CategoryWasteView(isFamily: productVM.scope == .family)
                                            } label: {
                                                HStack(spacing: 4) {
                                                    Image(systemName: "exclamationmark.triangle.fill")
                                                        .symbolRenderingMode(.multicolor)
                                                    Text("Category often wasted")
                                                }
                                                .font(.caption.weight(.semibold))
                                            }
                                        }
                                    }
                                    .foregroundStyle(.secondary)
                                }
                            }
                        }
                    }
                    .listStyle(.insetGrouped)
                    .scrollContentBackground(.hidden)
                    .padding(.horizontal, -20)
                    .contentMargins(.bottom, 100, for: .scrollContent)
                    .environmentObject(productVM)
                    .onAppear() {
                        print("Loading product data...")
                        guard let user = authVM.user else { return }
                        productVM.loadProducts(for: user)
                        analyticsVM.loadWasteRisks(for: user, family: productVM.scope == .family)
                    }
                    .refreshable {
                        guard let user = authVM.user else { return }
                        productVM.reloadCurrentScope(for: user)
                        analyticsVM.loadWasteRisks(for: user, family: productVM.scope == .family)
                    }
                }.padding(20)
            }
            // reference: https://www.hackingwithswift.com/quick-start/swiftui/how-to-present-a-new-view-using-sheets
            // https://www.swiftbysundell.com/articles/backgrounds-and-overlays-in-swiftui/
            .overlay(alignment: .bottom) {
                HStack {
                    addButton
                    Spacer()
                    produceButton
                    Spacer()
                    scanButton
                }
                .padding(.horizontal, 24)
                .padding(.bottom, 24) 
            }
            // reference: https://developer.apple.com/documentation/swiftui/view/task(id:priority:_:)
            .overlay(alignment: .top) {
                if let message = productVM.lastOutcomeMessage {
                    Text(message)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.primary)
                        .padding(.horizontal, 16)
                        .padding(.vertical, 10)
                        .background(.regularMaterial, in: Capsule())
                        .padding(.top, 8)
                        .transition(.move(edge: .top).combined(with: .opacity))
                        .task(id: message) {
                            try? await Task.sleep(for: .seconds(2))
                            withAnimation { productVM.lastOutcomeMessage = nil }
                        }
                }
            }.animation(.easeInOut, value: productVM.lastOutcomeMessage)
            // https://developer.apple.com/documentation/swiftui/view/safeareainset(edge:alignment:spacing:content:)
            // https://www.youtube.com/watch?v=QfDd9GxjFvk
            // https://www.youtube.com/watch?v=53lbqYYAPLw
            // https://www.youtube.com/watch?v=ccvWZ-bG_3Y
                .safeAreaInset(edge: .top) {
                    if let error = productVM.errorMessage, productVM.lastOutcomeMessage == nil {
                        HStack(spacing: 8) {
                            Image(systemName: "exclamationmark.triangle.fill")
                                .foregroundStyle(.orange)
                            Text(error)
                                .font(.subheadline)
                            Spacer()
                            
                            Button("Retry") {
                                guard let user = authVM.user else { return }
                                
                                productVM.reloadCurrentScope(for: user)
                            }
                            .font(.subheadline.weight(.semibold))
                        }
                        .padding(12)
                        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 12))
                        .padding(.horizontal)
                        .transition(.move(edge: .top).combined(with: .opacity))
                    }
                }
                .animation(.easeInOut, value: productVM.errorMessage)

            
            .sheet(isPresented: $showCamera, onDismiss: {
                if productVM.scannedProduct != nil { showScannedProduct = true }
            }) {
                CameraView(isPresented: $showCamera)
                    .environmentObject(dataScannerVM)
                    .environmentObject(authVM)
                    .environmentObject(productVM)
            }
            .sheet(isPresented: $showScannedProduct, onDismiss: {
                productVM.resetBarcodeLookup()   // full clear
            }) {
                AddProductView(prefill: productVM.scannedProduct)
                    .environmentObject(authVM)
                    .environmentObject(productVM)
            }
            //https://www.hackingwithswift.com/quick-start/swiftui/how-to-present-a-full-screen-modal-view-using-fullscreencover
            .fullScreenCover(isPresented: $prepPicture, onDismiss: {
                
                //get the classification
                guard let classifiedProduce: [String] = dataScannerVM.getClassification(img: img) else { return }
                classifications = classifiedProduce
                //reset image to prevent edge cases where user cancels and it tried to reclassify
                img = UIImage()
                showProduceAlert = true
            }){
                PhotoCaptureView(selectedImage: $img)
            }
            
            .sheet(isPresented: $showProduceClassification) {
                AddProductView(prefill: productVM.produce)
            }
            
            //https://www.avanderlee.com/swiftui/swiftui-alert-presenting/
            //trigger an alert once the classification is done, to allow user to confirm it is correct
            .alert("Produce Detected!", isPresented: $showProduceAlert, actions: {
                
                //present user with the top3 classifications, then have user select the correct one.
                //this can later be used to track when we do not get it right
                
                //placeholder for the classification, as alert loads before we populate the data.
                Button("\(classifications?[0].capitalized ?? "Placeholder")") {
                    
                    //cant find the produce in the dict
                    //this should never happen but setting it up just in case
                    guard let recommendedDate = productVM.produceExpectedExpiry[classifications![0]] else {
                        productVM.produce = Product(name: classifications![0].capitalized, quantity: 1, createdAt: "", category: ProductCategory.produce)
                        showProduceClassification = true
                        return
                    }
                    //https://www.appsdeveloperblog.com/add-days-months-or-years-to-current-date-in-swift/
                    //getting current date, then adding the expected amount of dates based on the dict in productvm, then loading it
                    let currentDate = Date()
                    var dateComponent = DateComponents()
                    dateComponent.day = recommendedDate
                    let futureDate = Calendar.current.date(byAdding: dateComponent, to: currentDate)
                    //https://www.donnywals.com/formatting-dates-in-swift-using-date-formatstyle-on-ios-15/
                    let formatted = futureDate!.formatted(.iso8601)
                    
                    guard let user = authVM.user else { return }

                    //set up the post call with the expected produce and what was actually picked
                    analyticsVM.pickedProduce(for: user, produceItem: ProduceItem(predictedProduce: classifications![0], chosenProduce: classifications![0]))
                    
                    productVM.produce = Product(name: classifications![0].capitalized, quantity: 1, createdAt: "", dateExpiration: formatted, category: ProductCategory.produce)
                    showProduceClassification = true
                    
                }
                .keyboardShortcut(.defaultAction)
                
                Button("Alternative - \(classifications?[1].capitalized ?? "Placerholder")") {
                    
                    //cant find the produce in the dict
                    //this should never happen but setting it up just in case
                    guard let recommendedDate = productVM.produceExpectedExpiry[classifications![1]] else {
                        productVM.produce = Product(name: classifications![1].capitalized, quantity: 1, createdAt: "", category: ProductCategory.produce)
                        showProduceClassification = true
                        return
                    }
                    //https://www.appsdeveloperblog.com/add-days-months-or-years-to-current-date-in-swift/
                    //getting current date, then adding the expected amount of dates based on the dict in productvm, then loading it
                    let currentDate = Date()
                    var dateComponent = DateComponents()
                    dateComponent.day = recommendedDate
                    let futureDate = Calendar.current.date(byAdding: dateComponent, to: currentDate)
                    
                    let formatted = futureDate!.formatted(.iso8601)
                    
                    guard let user = authVM.user else { return }
                    
                    analyticsVM.pickedProduce(for: user, produceItem: ProduceItem(predictedProduce: classifications![0], chosenProduce: classifications![1]))
                    
                    productVM.produce = Product(name: classifications![1].capitalized, quantity: 1, createdAt: "", dateExpiration: formatted, category: ProductCategory.produce)
                    showProduceClassification = true
                    
                }
                
                Button("Alternative - \(classifications?[2].capitalized ?? "Placerholder")") {
                    //cant find the produce in the dict
                    //this should never happen but setting it up just in case
                    guard let recommendedDate = productVM.produceExpectedExpiry[classifications![2]] else {
                        productVM.produce = Product(name: classifications![2].capitalized, quantity: 1, createdAt: "", category: ProductCategory.produce)
                        showProduceClassification = true
                        return
                    }
                    //https://www.appsdeveloperblog.com/add-days-months-or-years-to-current-date-in-swift/
                    //getting current date, then adding the expected amount of dates based on the dict in productvm, then loading it
                    let currentDate = Date()
                    var dateComponent = DateComponents()
                    dateComponent.day = recommendedDate
                    let futureDate = Calendar.current.date(byAdding: dateComponent, to: currentDate)
                    
                    let formatted = futureDate!.formatted(.iso8601)
                    
                    guard let user = authVM.user else { return }

                    analyticsVM.pickedProduce(for: user, produceItem: ProduceItem(predictedProduce: classifications![0], chosenProduce: classifications![2]))
                    
                    productVM.produce = Product(name: classifications![2].capitalized, quantity: 1, createdAt: "", dateExpiration: formatted, category: ProductCategory.produce)
                    showProduceClassification = true

                }
                
                Button("None of the above", role: .destructive) {
                    guard let user = authVM.user else { return }

                    analyticsVM.pickedProduce(for: user, produceItem: ProduceItem(predictedProduce: classifications![0], chosenProduce: "other"))
                    
                    productVM.produce = nil
                    showProduceClassification = true
                    
                }
                
                //destructive above auto adds the cancel button below
                
            }, message: {
                Text("Below is the produce detected, as well as alternatives")
            })
            
            // when a user didn't join a family yet
            // https://www.hackingwithswift.com/quick-start/swiftui/how-to-show-an-alert
            .alert("Join a family first", isPresented: $showJoinFamilyPrompt) {
                Button("Go to Families") {
                    showFamilyScreen = true
                }
                Button("Not now", role: .cancel) {
            
                }
            } message: {
                Text("Create or join a family to see everyone's products together")
            }
            //https://developer.apple.com/documentation/swiftui/view/navigationdestination(ispresented:destination:)
            
            .alert("Friendly Reminder", isPresented: $showTips) {
                Button("Got it") {
                    prepPicture = true
                    dataScannerVM.showClassificationTips = false
                }
            } message: {
                //https://stackoverflow.com/questions/24091233/how-to-write-a-multiline-string-in-swift
                Text("""
                    1. Ensure you center the produce in the picture \n
                    2. Avoid unnecessary background noise \n
                    3. Ensure no other produce is in the picture
                    """)
                }
            
            .navigationDestination(isPresented: $showFamilyScreen) {
                FamilyView()
            }
            .onChange(of: familyVM.hasFamily) {
                if !familyVM.hasFamily {
                    productVM.scope = .personal
                    
                    productVM.familyProducts = []
                    
                    productVM.hasLoadedFamilyProducts = false
                    
                    productVM.selectedMemberId = nil
                }
            }
            
        }
    }
//    private func addItem() {
//        let userInput = name
//        guard !userInput.isEmpty else { return }
//        groceryItems[selectedIndex].items.append(userInput)
//        name = ""
//    }
//    private func deleteItem(_ item: String) {
//        if let index = groceryItems[selectedIndex].items.firstIndex(of: item) {
//            groceryItems[selectedIndex].items.remove(at: index)
//        }
//    }

    private var scanButton: some View {
        Button {
            showCamera = true
        } label: {
            VStack(spacing: 4) {
                Image(systemName: "barcode.viewfinder")
                    .font(.system(size: 20, weight: .semibold))
                Text("Scan")
                    .font(.caption.weight(.semibold))
            }
            .foregroundStyle(.white)
            .frame(width: 72, height: 72)
            .background(Color("ProductListButton"))
            .clipShape(Circle())
            .shadow(color: .black.opacity(0.25), radius: 8, y: 4)
        }
    }
    
    private var produceButton: some View {
        Button {
            
            if (dataScannerVM.showClassificationTips){
                showTips = true
            } else {
                prepPicture = true

            }
            
        } label: {
            VStack(spacing: 4) {
                Image(systemName: "carrot")
                    .font(.system(size: 20, weight: .semibold))
                Text("Produce")
                    .font(.caption.weight(.semibold))
            }
            .foregroundStyle(.white)
            .frame(width: 72, height: 72)
            .background(Color("ProductListButton"))
            .clipShape(Circle())
            .shadow(color: .black.opacity(0.25), radius: 8, y: 4)
        }
    }
    
    private var addButton: some View {
        NavigationLink {
            AddProductView()
                .environmentObject(authVM)
        } label: {
            VStack(spacing: 4) {
                Image(systemName: "plus")
                    .font(.system(size: 20, weight: .semibold))
                Text("Add")
                    .font(.caption.weight(.semibold))
            }
            .foregroundStyle(.white)
            .frame(width: 72, height: 72)
            .background(Color("ProductListButton"))
            .clipShape(Circle())
            .shadow(color: .black.opacity(0.25), radius: 8, y: 4)
        }
    }
    
    // the scope of personal/family and functions for clickable pills
    // https://docs.swift.org/swift-book/documentation/the-swift-programming-language/thebasics/#Optional-Binding
    // https://docs.swift.org/swift-book/documentation/the-swift-programming-language/basicoperators/#Logical-Operators
    private func scopeChip(_ title: String, scope: ProductScope) -> some View {
        let isUnavailable = scope == .family && !familyVM.hasFamily
        
        return Button {
            if isUnavailable {
                showJoinFamilyPrompt = true
                return
            }
            productVM.scope = scope
            
            // loading the family list the first time Family is picked
            
            if scope == .family, !productVM.hasLoadedFamilyProducts, let user = authVM.user {
                productVM.loadFamilyProducts(for: user)
            }
            // Family risks cover the other members' products too
            if let user = authVM.user {
                analyticsVM.loadWasteRisks(for: user, family: scope == .family)
            }
        } label: {
            Text(title)
                .font(.caption.weight(.semibold))
                .padding(.horizontal, 14).padding(.vertical, 6)
                .background(productVM.scope == scope ? Color.primary.opacity(0.15) : Color.primary.opacity(0.05))
                .clipShape(Capsule())
                .opacity(isUnavailable ? 0.45 : 1)
        }
        .buttonStyle(.plain)
    }
    
    // "Everyone", "You", then the rest of the family user names
    private var memberChips: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                scopeChip("Personal", scope: .personal)
                scopeChip("Family", scope: .family)
                
                // members only when there's someone to filter between
                if productVM.scope == .family && sortedMembers.count > 1 {
                    Rectangle()
                        .fill(Color.primary.opacity(0.3))
                        .frame(width: 1, height: 20)
                        .padding(.horizontal, 4)
                    
                    memberChip("Everyone", id: nil)
                    ForEach(sortedMembers, id: \.member) { member in
                        memberChip(memberLabel(member), id: member.member)
                    }
                }
            }
        }
    }
    
    private func memberChip(_ title: String, id: String?) -> some View {
        Button {
            productVM.selectedMemberId = id
        } label: {
            Text(title)
                // reference for using a divider
                .font(.caption.weight(.medium))
                .padding(.horizontal, 12).padding(.vertical, 4)
                .background(productVM.selectedMemberId == id ? Color.primary.opacity(0.15) : Color.clear)
                .overlay(Capsule().stroke(Color.primary.opacity(0.3), lineWidth: 1))
                .clipShape(Capsule())
        }
        .buttonStyle(.plain)
    }
    
    private var sortedMembers: [FamilyMember] {
        let me = authVM.user?.uid
        let members = familyVM.familyMembers ?? []
        return members.filter { $0.member == me } + members.filter { $0.member != me }
    }
    
    private func memberLabel(_ member: FamilyMember) -> String {
        if member.member == authVM.user?.uid { return "You" }
        return member.firstName ?? member.email ?? "Member"
    }

    // The backend flags each product, not the category, so check the section's products
    private func isOftenWasted(_ products: [Product]) -> Bool {
        analyticsVM.wasteRisks.contains { risk in
            risk.categoryOftenWasted && products.contains { $0.id == risk.id }
        }
    }

}

#if DEBUG
#Preview(traits: .appEnvironment) {
    ProductListView()
}
#endif


struct ProductRowView: View {
    var product: Product
    @EnvironmentObject var authVM: AuthViewModel
    @EnvironmentObject var productVM: ProductViewModel
    @EnvironmentObject var analyticsVM: AnalyticsViewModel
    @EnvironmentObject var familyVM: FamilyViewModel
    
    @State private var showWasteReasons = false
    @State private var triggerDiagnosticWaste = false
    @State private var wasteDiagnostic = WasteReason.other
    @State private var setManually = false
    
    @State private var showQuantitySheet = false
    @State private var chosenOutcome = ProductOutcome.consumed
    @State private var amount = 1
    @State private var amountConfirmed = false

    
    private var isMarking: Bool {
        guard let id = product.id else { return false }
        return productVM.markingProductIds.contains(id)
    }
    
    private var wasteRisk: WasteRisk? {
        analyticsVM.wasteRisks.first { $0.id == product.id }?.risk
    }
    
    // Only in the Family View
    private var ownerLabel: String? {
        guard productVM.scope == .family, let ownerId = product.ownerId else { return nil}
        
        return ownerId == authVM.user?.uid ? "You" : (product.ownerName ?? "Member")
    }
    
    // position of owner in family list -> palette colour
    private var ownerColor: Color {
        let index = familyVM.familyMembers?.firstIndex { $0.member == product.ownerId } ?? 0
        return OwnerBadge.palette[index % OwnerBadge.palette.count]
    }
    
    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text(product.name)
                    .font(.body.weight(.medium))
                    .foregroundColor(Color("ProductRowText"))
                    .lineLimit(1)
                
                HStack(spacing: 8) {
                    
                    ExpiryLabel(product: product)
                    
                    DatePill(product: product)
                        .lineLimit(1)
                        .fixedSize()
                    
                    // Outlined like the quantity so it doesn't read as another expiry date
                    if let wasteRisk {
                        Text("\(wasteRisk.rawValue.capitalized) risk")
                            .font(.caption2.weight(.medium))
                            .foregroundStyle(riskColor(wasteRisk))
                            .padding(.horizontal, 6)
                            .overlay(Capsule().stroke(riskColor(wasteRisk), lineWidth: 1))
                    }
                }
                
                if let ownerLabel {
                    OwnerBadge(name: ownerLabel, color: ownerColor)
                }
            }
            
            Spacer()
            
            Text("Qty \(product.quantity)")
                .font(.system(size: 12, weight: .medium))
                .foregroundColor(Color("ProductRowSecondaryText"))
                .padding(.horizontal, 6)
                .padding(.vertical, 1)
                .overlay(Capsule().stroke(Color("ProductRowQuantityBorder"), lineWidth: 1))
            
            outcomeButton
        }
        // List's default row turns dark grey in dark mode, which clashes with the light gradients
        // https://www.hackingwithswift.com/quick-start/swiftui/how-to-set-the-background-color-of-list-rows-using-listrowbackground
        .listRowBackground(Color("ProductRowBackground"))
        // hidden link: tapping the row opens EditProductView without List's automatic chevron
        .background {
            NavigationLink {
                EditProductView(product: product)
                    .environmentObject(productVM)
                    .environmentObject(authVM)
            } label: {
                EmptyView()
            }
            .opacity(0)
        }
        .confirmationDialog("Why was it wasted?", isPresented: $showWasteReasons, titleVisibility: .visible) {
            ForEach(WasteReason.allCases) { reason in
                Button(reason.displayName) { mark(.wasted, reason: reason) }
            }
            Button("Cancel", role: .cancel) { }
        } message: {
            Text(amount < product.quantity
                 ? "\(amount) of \(product.quantity) will be removed. \(product.quantity - amount) stay on your list."
                 : "\(product.name) will be removed from your list.")
        }
        
        .alert("Waste Reason", isPresented: $triggerDiagnosticWaste, actions: {
            Button("Confirm") {
               
                mark(.wasted, reason: wasteDiagnostic)
                
            }
            .keyboardShortcut(.defaultAction)
            
            //https://stackoverflow.com/questions/73616346/swiftui-how-to-hide-cancel-button-in-alert-window
            //hiding the cancel button by not using the roles
            Button("Something else", role: .destructive) {
               setManually = true
            }
        }, message: {
            Text("Predicted Reason: \(wasteDiagnostic.displayName)")
        })
        //https://www.hackingwithswift.com/quick-start/swiftui/how-to-run-some-code-when-state-changes-using-onchange
        //previous version seemed to have issue because we dismiss alert and present dialog at same time, this lets it finish first
        .onChange(of: triggerDiagnosticWaste) {
            if !triggerDiagnosticWaste && setManually {
                setManually = false
                showWasteReasons = true
                
            }
        }
        // onDismiss runs once the sheet has fully closed, so the waste alert can open safely
        // https://developer.apple.com/documentation/swiftui/view/sheet(ispresented:ondismiss:content:)
        .sheet(isPresented: $showQuantitySheet, onDismiss: {
            if amountConfirmed {
                amountConfirmed = false
                continueMarking()
            }
        }) {
            MarkProductQuantitySheet(product: product, outcome: chosenOutcome, amount: $amount) {
                amountConfirmed = true
                showQuantitySheet = false
            }
        }
    }
    
    private var outcomeButton: some View {
        // reference: https://developer.apple.com/documentation/swiftui/menu
        Menu {
            Button("Consumed", systemImage: "fork.knife") { choose(.consumed) }
            Button("Wasted", systemImage: "trash", role: .destructive) {
                //https://www.swiftbysundell.com/articles/building-an-async-swiftui-button/
    
                //show regular overview of reasons if other is returned from api
                choose(.wasted)
                 }
        }
        label: {
            ZStack {
                if isMarking {
                    ProgressView()
                } else {
                    Image(systemName: "xmark")
                        .font(.system(size: 16, weight: .medium))
                        .foregroundStyle(Color("ProductRowOutcomeButton"))
                }
            }
            .frame(width: 36, height: 36)
            .contentShape(Rectangle())
        }
        .disabled(isMarking)
        .accessibilityLabel("Mark \(product.name) as consumed or wasted")
        .buttonStyle(.borderless)
    }
    
    // Consumed or wasted was picked. More than 1 unit means ask how many first
    private func choose(_ outcome: ProductOutcome) {
        chosenOutcome = outcome
        amount = max(product.quantity, 1)
        
        // starts at the whole product; old docs may have quantity 0
        if product.quantity > 1 {
            showQuantitySheet = true
        } else {
            continueMarking()
        }
    }
    
    private func continueMarking() {
        guard chosenOutcome == .wasted else {
            mark(.consumed); return
        }
        
        Task {
            if let user = authVM.user {
                wasteDiagnostic = await productVM.findWasteDiagnostic(for: user, product: product)
            }
            // show regular overview of reasons if other is returned from api
            if wasteDiagnostic == WasteReason.other {
                showWasteReasons = true
            } else {
                triggerDiagnosticWaste = true
            }
        }
    }
    
    private func mark(_ outcome: ProductOutcome, reason: WasteReason? = nil) {
        guard let user = authVM.user else { return }
        productVM.markOutcome(for: user, product: product, outcome: outcome, wasteReason: reason, quantity: amount)
    }
    
    private func riskColor(_ risk: WasteRisk) -> Color {
        switch risk {
        case .high: return Color("WasteRiskHigh")
        case .medium: return Color("WasteRiskMedium")
        case .low: return Color("WasteRiskLow")
        }
    }
    
    
    
}

struct OwnerBadge: View {
    let name: String
    var color: Color = Color("ProductListGradientPriamry")
    
    // one colour per family member, picked by their position in the family list
    static let palette: [Color] = [.blue, .orange, .purple, .pink, .teal, .indigo, .red, .brown]
    
    var body: some View {
        HStack(spacing: 4) {
            Text(String(name.prefix(1)).uppercased())
                .font(.system(size: 8, weight: .bold))
                .foregroundStyle(.white)
                .frame(width: 14, height: 14)
                .background(color, in: Circle())
            Text(name)
                .font(.system(size: 11, weight: .medium))
                .foregroundStyle(Color("ProductRowSecondaryText"))
        }
    }
}

// "Added Nov 26" for produce, "Exp Dec 5" for everything else
// nothing if there's no date
private struct DatePill: View {
    var product: Product
    
    var body: some View {
        if let text {
            Text(text)
                .font(.caption2.weight(.medium))
                .foregroundColor(Color("ProductRowSecondaryText"))
                .padding(.horizontal, 6)
                .overlay(Capsule().stroke(Color("ProductRowQuantityBorder"), lineWidth: 1))
        }
    }
    
    private var text: String? {
        if product.category == .produce, let added = product.addedDate {
            return "Added \(shortened(added))"
        }
        if let expiry = product.expiryDate {
            return "Exp \(shortened(expiry))"
        }
        return nil
    }
    
    private func shortened(_ date: Date) -> String {
        date.formatted(.dateTime.month(.abbreviated).day())
    }
    
}

// reference: https://developer.apple.com/documentation/swiftui/viewbuilder
// coloured line under the product name; fresh products show nothing
private struct ExpiryLabel: View {
    var product: Product
    
    var body: some View {
        switch product.expiryStatus() {
        case .expired:
            label("Expired", color: Color("ExpiryExpired"), weight: .bold)
                .accessibilityLabel("Expired")
        case .today:
            label("Expires Today", color: Color("ExpiryToday"))
                .accessibilityLabel("Expires today")
        case .tomorrow:
            label("Expires Tomorrow", color: Color("ExpiryTomorrow"))
                .accessibilityLabel("Expires tomorrow")
        case .soon:
            label("Expires Soon", color: Color("ExpirySoon"))
            // "Soon" hides the real count, so VoiceOver reads it out
                .accessibilityLabel("Expires in \(product.daysUntilExpiry() ?? 0) days")
        case .fresh:
            EmptyView()
        }
    }
    
    private func label(_ text: String, color: Color, weight: Font.Weight = .medium) -> some View {
        Text(text)
            .font(.caption2.weight(weight))
            .foregroundColor(color)
    }
}
        
        
    

