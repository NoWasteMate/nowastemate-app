//
//  RootView.swift
//  nowastemate-app
//
//  Created by Zackary Overend on 25/11/25.
//

import SwiftUI

// One case per tab so the TabView selection can be set via code
// https://www.hackingwithswift.com/quick-start/swiftui/how-to-embed-views-in-a-tab-bar-using-tabview
enum RootTab {
    case home
    case inventory
    case recipes
    case families
}

struct RootView: View {
    @EnvironmentObject var authVM: AuthViewModel
    @EnvironmentObject var familyVM: FamilyViewModel
    @EnvironmentObject var recipeVM: RecipeViewModel
    @EnvironmentObject var productVM: ProductViewModel
    @EnvironmentObject var analyticsVM: AnalyticsViewModel
    @Environment(\.scenePhase) var scenePhase

    @State private var selectedTab: RootTab = .home
    @State private var showsSplash = true

    // Name, score and Likely to Waste all filled in so Home doesn't show spinners
    private var isHomeReady: Bool {
        let hasScore = analyticsVM.wasteScore != nil || analyticsVM.scoreErrorMessage != nil
        return authVM.userInfo != nil && productVM.hasLoadedProducts && hasScore
    }
    
    
    var body: some View {
        
        
        
        if authVM.isSignedIn {
           
            NavigationStack {
                TabView(selection: $selectedTab) {
                    Tab("Home", systemImage: "house", value: .home) {
                        HomeView(selectedTab: $selectedTab)
                    }

                    Tab("Inventory", systemImage: "checklist", value: .inventory) {
                        ProductListView()
                    }

                    Tab("Recipes", systemImage: "book.pages.fill", value: .recipes) {
                        RecipeListView()
                    }
        
                    
                    Tab("Families", systemImage: "person.3.fill", value: .families) {
                        FamilyView()
                        
                    }
                }
                //alert for families at a root level, this way it can fire in any view below where it would apply
                //https://stackoverflow.com/questions/79039714/swiftui-alert-cant-be-triggered-from-subview
                .alert("An error has occurred", isPresented: $familyVM.displayError, actions: {
                    
                    Button("OK", role: .confirm) {
                        
                    }
                    
                    
                }, message: {
                    Text("\(familyVM.errorMessage ?? "Error"). Please contact the NoWasteMate Support Team.")

                })
                .environmentObject(authVM)
                .environmentObject(familyVM)
                .environmentObject(recipeVM)
                .environmentObject(productVM)
                .environmentObject(analyticsVM)
             
            }
            .onAppear{
                if let user = authVM.user {
                    recipeVM.loadRecipes(for: user)
                    recipeVM.loadSuggestedRecipes(for: user)
                    familyVM.findExistingFamily(for: user)
                    productVM.loadProductTypes(for: user)
                    productVM.authVM = authVM
                    authVM.productVM = productVM
                }
            }
            // Found that expiry labels only work out the days left when a view redraws, so the ios app left in the background overnight kept showing yesterday's labels
            // Reloading also reschedules notifications and picks up the family members edits
            // https://www.hackingwithswift.com/quick-start/swiftui/how-to-detect-when-your-app-moves-to-the-background-or-foreground-with-scenephase
            // The article's single parameter onChange is deprecated. Xcode suggested adding the old value as a first parameter
            .onChange(of: scenePhase) { _, newPhase in
                if newPhase == .active {
                    if let user = authVM.user {
                        if productVM.hasLoadedProducts {
                            productVM.loadProducts(for: user)
                        }
                        if productVM.hasLoadedFamilyProducts {
                            productVM.loadFamilyProducts(for: user)
                        }
                        if recipeVM.hasLoadedFamilyRecipes {
                            recipeVM.loadFamilyRecipes(for: user)
                        }
                    }
                }
            }
            .overlay {
                if showsSplash {
                    LaunchSplashView()
                        .transition(.opacity)
                }
            }
            .onChange(of: isHomeReady, initial: true) { _, isReady in
                if isReady {
                    withAnimation {
                        showsSplash = false
                    }
                }
            }
            // Gives up after 3 seconds so a slow or failed load falls back to Home's loading states
            .task {
                try? await Task.sleep(for: .seconds(3))
                withAnimation {
                    showsSplash = false
                }
            }
        } else {
            NavigationStack {
                LogInView()
                    .environmentObject(authVM)
            }
            .onAppear {
                showsSplash = true
                productVM.resetProducts()
                recipeVM.resetRecipes()
                analyticsVM.resetAnalytics()
            }
        }
    }
}


#if DEBUG
#Preview(traits: .appEnvironment) {
    RootView()
}
#endif
