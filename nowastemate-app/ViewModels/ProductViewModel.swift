//
//  ProductViewModel.swift
//  nowastemate-app
//
//  Created by Julius Nillo on 2025-11-27.
//

// references: https://developer.apple.com/documentation/swift/array
// https://developer.apple.com/documentation/combine/published

// https://developer.apple.com/documentation/swift/set
// https://developer.apple.com/documentation/swift/result
// https://developer.apple.com/documentation/swiftui/withanimation(_:_:)
// https://docs.swift.org/swift-book/documentation/the-swift-programming-language/typecasting/

import Foundation
import SwiftUI
import FirebaseAuth
import Combine
import UserNotifications

enum IngredientAvailability {
    case owned
    case familyOwned
    case missing
    case unknown
}

enum ProductScope {
    case personal
    case family
}

class ProductViewModel: ObservableObject {
    @Published var products: [Product] = []
    @Published var errorMessage: String?
    @Published var hasLoadedProducts = false
    
    @Published var scannedProduct: Product?
    
    @Published var produce: Product?
    
    @Published var isLookingUpBarcode = false
    @Published var barcodeErrorMessage: String?
    // allows the user can still continue to a blank form.
    @Published var canAddManually = false

    // VisionKit keeps firing didAdd for the same barcode, so only look each one up once.
    private var lastLookedUpBarcode: String?
    
    @Published var lastOutcomeMessage: String?
    // this stops multiple requests being processed
    @Published var markingProductIds: Set<String> = []

    @Published var productTypes: [ProductType] = []
    
    // seeing family products
    @Published var scope: ProductScope = .personal
    @Published var familyProducts: [Product] = []
    @Published var hasLoadedFamilyProducts = false
    // nil means everybody
    @Published var selectedMemberId: String? = nil
    
    @Published var produceExpectedExpiry: [String : Int] = [
        "apple": 7,
        "banana": 4,
        "beetroot": 14,
        "cabbage": 14,
        "capsisum": 14,
        "carrot": 30,
        "cauliflower": 10,
        "chili pepper": 7,
        "corn": 5,
        "cucumber": 7,
        "eggplant": 5,
        "garlic": 30,
        "ginger": 14,
        "grapes": 7,
        "jalapeno": 10,
        "kiwi": 7,
        "lemon": 7,
        "lettuce": 7,
        "mango": 4,
        "onion": 60,
        "orange": 7,
        "paprika": 14,
        "pear": 7,
        "peas": 7,
        "pineapple": 14,
        "pomegranate": 7,
        "potato": 60,
        "raddish": 30,
        "soy beans": 30,
        "spinach": 7,
        "sweetcorn": 5,
        "sweetpotato": 60,
        "tomato": 7,
        "turnip": 14,
        "watermelon": 14
    ]
    
    @Published var isSavingProduct = false
    
    // what the list will show (own products, or family's filtered by member)
    var visibleProducts: [Product] {
        switch scope {
        case .personal:
            return products
        case .family:
            guard let selectedMemberId else {
                return familyProducts
            }
            return familyProducts.filter {
                $0.ownerId == selectedMemberId
            }
        }
    }
    
    private var productTypesVersion: Int?
    private var productTypeMatcher = ProductTypeMatcher(types: [])
    private var productTypeParents: [String: [String]] = [:]

    //Lets previews (& future unit tests) pass a mock service with sample data + defaults to the .shared version for the app
    // https://www.swiftbysundell.com/articles/mocking-in-swift/
    private let service: ProductServiceProtocol
    private let productTypeService = ProductTypeService.shared
    
    //https://stackoverflow.com/questions/59491675/how-to-pass-environmentobject-into-view-model-in-swiftui
    //we need an instance of the authvm so we can pull their notification settings
    var authVM: AuthViewModel?


    init(service: ProductServiceProtocol = ProductService.shared) {
        self.service = service
    }


    // compactMap allows for nil items to be in the list
    // https://developer.apple.com/documentation/swift/sequence/compactmap(_:)
    private func ownedProductIds(in products: [Product]) -> Set<String> {
        Set(products.compactMap { $0.id })
    }

    private func ownedProductNames(in products: [Product]) -> Set<String> {
        Set(products.map { normalizedName($0.name) })
    }

    // Each owned type plus every type above it, so owning "chicken-breast" also covers "chicken-meat" and "chicken"
    // Parents only list one level up, so this walks the chain with a stack like a depth first search
    // https://www.kodeco.com/661-swift-algorithm-club-swift-depth-first-search
    private func ownedProductTypes(in products: [Product]) -> Set<String> {
        var owned: Set<String> = []
        var toVisit = products.compactMap { $0.productType }

        while !toVisit.isEmpty {
            let key = toVisit.removeLast()
            if owned.contains(key) { continue }
            owned.insert(key)
            toVisit.append(contentsOf: productTypeParents[key] ?? [])
        }
        return owned
    }

    func loadProducts(for user: User){

        service.getProducts(user: user) {result in
            switch result {
            case .success(let products):
                self.products = products
                self.hasLoadedProducts = true
                self.errorMessage = nil
                
                //https://www.hackingwithswift.com/read/21/2/scheduling-notifications-unusernotificationcenter-and-unnotificationrequest
                //we have the products available here, to ensure we can schedule notifications easily and keep them current, it makes sense to do it in bulk whenever updates are made, this also ensures they are consistent. This also ensures they only fire once it is successful
                let center = UNUserNotificationCenter.current()
                //wipe the existing list of scheduled notification
                center.removeAllPendingNotificationRequests()
                //iterate through the products and schedule the notifications
                //reload here will also ensure that edits from family members will remove/add the application notifications once the joint list is in place
                                
                for product in self.products {
                    NotificationService.shared.schedule(product: product, notificationDays: self.authVM?.userInfo?.notificationDays ?? 1, notificationHour: self.authVM?.userInfo?.notificationHour ?? 9)
                }
                
            case .failure(let error):
                self.errorMessage = error.localizedDescription
            
            }
        }
    }
    
    // mirrors loadProducts, but leaves notifications alone so other members' products don't get scheduled
    // https://developer.apple.com/documentation/swift/result
    // https://gurjit-singh.medium.com/how-to-use-completion-handler-in-swift-d1c26b30c67
    // https://developer.apple.com/documentation/combine/published
    func loadFamilyProducts(for user: User) {
        service.getFamilyProducts(user: user) {result in
            switch result {
            case .success(let products):
                self.familyProducts = products
                self.hasLoadedFamilyProducts = true
                self.errorMessage = nil
                
            case.failure(let error):
                self.errorMessage = error.localizedDescription
            }
        }
    }
    
    func reloadCurrentScope(for user: User) {
        switch scope {
        case .personal: loadProducts(for: user)
        case .family: loadFamilyProducts(for: user)
        }
    }
 
    // Shows the saved list straight away, then asks the backend if there's a newer version
    // Article example is in javascript but i've applied the same thought process.
    // https://web.dev/articles/offline-cookbook#cache-then-network
    func loadProductTypes(for user: User) {
        if productTypes.isEmpty, let saved = productTypeService.loadSavedList() {
            setProductTypes(saved.types ?? [])
            productTypesVersion = saved.version
        }
        productTypeService.fetchProductTypes(user: user, version: productTypesVersion) { result in
            switch result {
            case .success(let list):
                // upToDate comes back with no types, so keep what we have
                guard let types = list.types else { return }
                self.setProductTypes(types)
                self.productTypesVersion = list.version
            case .failure(let error):
                // Not shown to the user, the saved list still works
                print(error)
            }
        }
    }

    // Builds the matcher once per list instead of on every keystroke
    func setProductTypes(_ types: [ProductType]) {
        productTypes = types
        productTypeMatcher = ProductTypeMatcher(types: types)

        // Looked up by key for every recipe ingredient so build it once here instead of searching the whole list each time
        productTypeParents = [:]
        for type in types {
            productTypeParents[type.key] = type.parents
        }
    }

    func suggestProductTypes(text: String) -> [ProductType] {
        productTypeMatcher.suggestions(for: text)
    }

    func productTypeName(for key: String) -> String {
        if let match = productTypes.first(where: { $0.key == key }) {
            return match.name.capitalized
        }
        return key.capitalized
    }
    //same as above, but instead return the whole product type so we can show the guidance
    func findProductType(for key: String) -> ProductType? {
        if let match = productTypes.first(where: { $0.key == key }) {
            return match
        }
        return nil
    }

    func resolveProductType(for user: User, name: String, tags: [String]? = nil, completion: @escaping (String?) -> Void) {
        service.resolveProductType(user: user, name: name, tags: tags) { result in
            switch result {
            case .success(let resolved):
                completion(resolved.productType)
            case .failure(let error):
                // Save still works without a match, so the error isn't shown
                print(error)
                completion(nil)
            }
        }
    }

    // The view model is app-scoped instead of account levll, so it outlives sign out. Clear it to fix this carryover
    func resetProducts() {
        products = []
        errorMessage = nil
        hasLoadedProducts = false
        familyProducts = []
        hasLoadedFamilyProducts = false
        scope = .personal
        selectedMemberId = nil
        markingProductIds = []
        lastOutcomeMessage = nil
        resetBarcodeLookup()
    }

    func addProducts(for user: User, product: Product, onSuccess: (() -> Void)? = nil) {
        
        isSavingProduct = true
        
        service.addProduct(user: user, product: product) { result in
            self.isSavingProduct = false
            switch result {
            case .success:
                self.errorMessage = nil
                self.loadProducts(for: user)
                if self.hasLoadedFamilyProducts
                {
                    self.loadFamilyProducts(for: user)
                }
                onSuccess?()
            case .failure(let error):
                self.errorMessage = error.localizedDescription
            }
            
        }
    }
    
    func lookUpBarcode(for user: User, barcode: String) {
        guard !isLookingUpBarcode, barcode != lastLookedUpBarcode else { return }
        
        lastLookedUpBarcode = barcode
        isLookingUpBarcode = true
        barcodeErrorMessage = nil
        canAddManually = false
        
        service.getBarcodeDetails(user: user, barcode: barcode) { result in
            self.isLookingUpBarcode = false
            
            switch result {
            case .success(let product):
                self.scannedProduct = product
            case .failure(let error):
                switch error as? BarcodeLookupError {
                case .notFound(let message):
                    self.barcodeErrorMessage = message
                    self.canAddManually = true
                case .unsupported:
                    self.barcodeErrorMessage = "This barcode isn't supported"
                case .unauthorized:
                    self.barcodeErrorMessage = "Please sign in again"
                case .retry(let message):
                    self.barcodeErrorMessage = message
                case .none:
                    self.barcodeErrorMessage = "Barcode service unavailable, try again"
                }
            }
        }
    }

    func retryBarcodeLookup(for user: User) {
        guard let barcode = lastLookedUpBarcode else { return }
        lastLookedUpBarcode = nil          // clear so the guard above lets it through
        lookUpBarcode(for: user, barcode: barcode)
    }

  
    // data from the camera sheet closing and can be handed to AddProductView
    func resetScanSession() {
        isLookingUpBarcode = false
        barcodeErrorMessage = nil
        canAddManually = false
        lastLookedUpBarcode = nil
    }

    // used when the Add Product sheet closes, and on sign out
    func resetBarcodeLookup() {
        resetScanSession()
        scannedProduct = nil
    }
    
//    func deleteProduct(for user: User, product: Product) {
//        service.deleteProduct(user: user, product: product) { result in
//            switch result {
//            case .success:
//                self.products.removeAll { $0.id == product.id }
//                self.familyProducts.removeAll { $0.id == product.id }
//                // Deleted products were still getting expiry notifications
//                NotificationService.shared.cancel(product: product)
//                self.errorMessage = nil
//            case .failure(let error):
//                self.errorMessage = error.localizedDescription
//            }
//        }
//    }
    
    func editProduct(for user: User, product: Product, onSuccess: (() -> Void)? = nil) {
        isSavingProduct = true
        service.editProduct(user: user, product: product) { result in
            self.isSavingProduct = false
            switch result {
            case .success:
                if let index = self.products.firstIndex(where: { $0.id == product.id }) {
                    self.products[index] = product
                    //after update, we schedule the notification
                    //https://stackoverflow.com/questions/46437880/unnotificationrequest-requires-unique-identifier-but-fires-on-duplicates-too
                    //using the product id will allow us to manage the notifications easily
                    //clearing the notification in case of a scenario where they backdate or similar where schedule would terminate
                    //wipe the existing scheduled notification(s)
                    NotificationService.shared.cancel(product: product)
                    
                    //set them up again with changes if needed
                    NotificationService.shared.schedule(product: product, notificationDays: self.authVM?.userInfo?.notificationDays ?? 1, notificationHour: self.authVM?.userInfo?.notificationHour ?? 9)
                }
                if let index = self.familyProducts.firstIndex(where: {
                    $0.id == product.id
                }) {
                    self.familyProducts[index] = product
                }
                self.errorMessage = nil
                onSuccess?()
            case .failure(let error):
                self.errorMessage = error.localizedDescription
                
            }
        }
    }
    
    func markOutcome(for user: User, product: Product, outcome: ProductOutcome, wasteReason: WasteReason? = nil, quantity: Int? = nil) {
        guard let id = product.id, !markingProductIds.contains(id) else { return }
        markingProductIds.insert(id)

        service.markProductOutcome(user: user, product: product, outcome: outcome, wasteReason: wasteReason, quantity: quantity) { result in
            self.markingProductIds.remove(id)

            switch result {
            case .success(let remaining):
                // "consumed" or "wasted" or "expired"
                let label = wasteReason.map { "wasted - \($0.displayName)" } ?? outcome.rawValue
                
                if remaining > 0, let quantity {
                    // partly marked: the row stays with what is left, and so does the expiry reminder
                    withAnimation {
                        if let i = self.products.firstIndex(where: { $0.id == id
                        }) {
                            self.products[i].quantity = remaining
                        }
                        if let i = self.familyProducts.firstIndex(where: {
                            $0.id == id
                        }) {
                            self.familyProducts[i].quantity = remaining
                        }
                    }
                    self.lastOutcomeMessage = "Marked \(quantity) of \(quantity + remaining) as \(label)"
                } else {
                    // whole product marked: same as today
                    withAnimation {
                        self.products.removeAll { $0.id == id }
                        self.familyProducts.removeAll { $0.id == id }
                    }
                    self.lastOutcomeMessage = "Marked as \(label)"
                    NotificationService.shared.cancel(product: product)
                    
                }
                self.errorMessage = nil

            case .failure(let error):
                self.errorMessage = error.localizedDescription
                self.lastOutcomeMessage = error.localizedDescription

                switch error as? ProductOutcomeError {
                case .alreadyMarked:
                    withAnimation
                    {
                        self.products.removeAll { $0.id == id }
                        self.familyProducts.removeAll { $0.id == id }
                    }
                    NotificationService.shared.cancel(product: product)
                case .notFound, .notEnoughLeft:
                    // the list is out of date (deleted, or a family member marked part of it):
                    self.loadProducts(for: user)
                    self.reloadCurrentScope(for: user)
                default:
                    break
                }
            }
        }
    }

    // A recipe stores the productId it was generated from, but that is just a snapshot and not updating based on live product availability
    func availability(for ingredient: Ingredient) -> IngredientAvailability {
        guard hasLoadedProducts else { return .unknown }

        if isMatched(ingredient, in: products) {
            return .owned
        }
        // The family list has the user's own products too, so it's only checked after theirs
        if hasLoadedFamilyProducts && isMatched(ingredient, in: familyProducts) {
            return .familyOwned
        }
        return .missing
    }

    private func isMatched(_ ingredient: Ingredient, in products: [Product]) -> Bool {
        // Type first so "PC Free-Run Large Eggs" counts for an "egg" ingredient, then the old id/name check
        if let productType = ingredient.productType, ownedProductTypes(in: products).contains(productType) {
            return true
        }

        let productId = ingredient.productId ?? ""
        let hasMatchingId = !productId.isEmpty && ownedProductIds(in: products).contains(productId)

        let ingredientName = normalizedName(ingredient.name)
        let hasMatchingName = ownedProductNames(in: products).contains(ingredientName)

        return hasMatchingId || hasMatchingName
    }
    
    // Like availability(for:) but checks one product against the ingredients, used to pre-tick products for recipe feedback
    func isUsed(_ product: Product, in ingredients: [Ingredient]) -> Bool {
        var productTypes: Set<String> = []
        var toVisit = [product.productType].compactMap { $0 }

        while !toVisit.isEmpty {
            let key = toVisit.removeLast()
            if productTypes.contains(key) { continue }
            productTypes.insert(key)
            toVisit.append(contentsOf: productTypeParents[key] ?? [])
        }

        return ingredients.contains { ingredient in
            let hasMatchingType = ingredient.productType.map { productTypes.contains($0) } ?? false
            let hasMatchingId = product.id != nil && ingredient.productId == product.id
            let hasMatchingName = normalizedName(ingredient.name) == normalizedName(product.name)
            return hasMatchingType || hasMatchingId || hasMatchingName
        }
    }

    // Normalize names so matching ignores capitalization, accents, and extra spaces provided by user.
    // https://stackoverflow.com/questions/25525171/uitextview-highlight-all-matches-using-swift
    private func normalizedName(_ name: String) -> String {
        let trimmedName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmedName.folding(
            options: [.diacriticInsensitive, .caseInsensitive],
            locale: .current
        )
    }


    func ownedIngredientCount(in ingredients: [Ingredient]) -> Int? {
        guard hasLoadedProducts else { return nil }
        // Counts what's anywhere in the house, not just the user's own products
        return ingredients.filter {
            let availability = availability(for: $0)
            return availability == .owned || availability == .familyOwned
        }.count
    }
    
    //ref https://www.hackingwithswift.com/quick-start/concurrency/how-to-use-continuations-to-convert-completion-handlers-into-async-functions
    //have to ensure call is finished before we proceed with showing the options
    func findWasteDiagnostic(for user: User,product: Product) async -> WasteReason {
        
        //ensure we wait for the diagnostic
        let diagnostic: WasteReason = await withCheckedContinuation { continuation in
            self.service.getWasteDiagnostic(user: user, product: product) { result in
                    switch result {
                    //diagnostic is gathered and passes to resume
                    case .success(let wasteReason):
                        continuation.resume(returning: wasteReason)
                    case .failure(let error):
                        self.errorMessage = error.localizedDescription
                        print(self.errorMessage)
                        //to ensure errors are not jarring, we will simply return other here, which in turn will display the full list instead
                        continuation.resume(returning: WasteReason.other)
                    }
                
            }
        }
        
        return diagnostic
        
    }
}
