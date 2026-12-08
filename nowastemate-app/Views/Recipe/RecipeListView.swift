//
//  RecipeListView.swift
//  nowastemate-app
//
//  Created by Zackary Overend on 15/11/25.
//

import SwiftUI
import FirebaseAuth

struct RecipeListView: View {
    
    @State private var searchText = ""
    @State private var showGenerateSheet = false
    @State private var showJoinFamilyPrompt = false
    @State private var showFamilyScreen = false
    @EnvironmentObject var recipeVM: RecipeViewModel
    @EnvironmentObject var productVM: ProductViewModel
    @EnvironmentObject var authVM: AuthViewModel
    @EnvironmentObject var familyVM: FamilyViewModel

    // Autocomplete adds a space after the word so "chicken " would miss everything. remove whitespace. 
    private var searchQuery: String {
        searchText.trimmingCharacters(in: .whitespaces)
    }
    
    var body: some View {
        NavigationStack{
            ZStack{
                MeshBackground(palette: .recipe)
                    .ignoresSafeArea()
                VStack {

                    VStack {
                        HStack {
                            Text("My Cookbook")
                                .font(.system(.largeTitle, design: .serif, weight: .bold))

                            Spacer()
                        }

                        HStack {
                            Image(systemName: "magnifyingglass")
                            TextField("Search Recipes", text: $searchText)
                        }
                        .padding(12)
                        .glassEffect(.regular, in: .capsule)
                    }
                    .padding(20)

                    ScrollView(){
                        VStack(alignment: .leading){
                            // Hidden while searching so the matches show first
                            if searchQuery.isEmpty && (!recipeVM.hasLoadedSuggestedRecipes || !recipeVM.suggestedRecipes.isEmpty) {
                                SubtitleHeader(subtitleText: "Suggested for you")
                                    .padding(.horizontal, 20)

                                if recipeVM.hasLoadedSuggestedRecipes {
                                    GlassCardCarousel(recipes: recipeVM.suggestedRecipes)
                                } else {
                                    // Empty card holds the row's space while it loads so Saved Recipes doesn't jump down
                                    Color.clear
                                        .frame(height: GlassCardCarousel.cardHeight)
                                        .overlay {
                                            ProgressView()
                                        }
                                        .glassEffect(.regular, in: .rect(cornerRadius: 24))
                                        .padding(.vertical)
                                        .padding(.horizontal, 20)
                                }
                            }

                            SubtitleHeader(subtitleText: "Saved Recipes")
                                .padding(.horizontal, 20)

                            // Same Personal and Family chips as the product list
                            HStack(spacing: 8) {
                                Button {
                                    recipeVM.scope = .personal
                                } label: {
                                    RecipeScopeChip(title: "Personal", isSelected: recipeVM.scope == .personal)
                                }

                                Button {
                                    if familyVM.hasFamily {
                                        recipeVM.scope = .family
                                        // Load the family list the first time Family is picked
                                        if !recipeVM.hasLoadedFamilyRecipes, let user = authVM.user {
                                            recipeVM.loadFamilyRecipes(for: user)
                                        }
                                    } else {
                                        showJoinFamilyPrompt = true
                                    }
                                } label: {
                                    RecipeScopeChip(title: "Family", isSelected: recipeVM.scope == .family, isUnavailable: !familyVM.hasFamily)
                                }
                            }
                            .buttonStyle(.plain)
                            .padding(.horizontal, 20)
                            .padding(.bottom, 12)

                            GeneratedRecipeList(searchText: searchQuery)
                            Spacer()
                        }
                    }
                    // Keeps the button above the tab bar while the list scrolls
                    // https://developer.apple.com/documentation/swiftui/view/safeareainset(edge:alignment:spacing:content:)
                    .safeAreaInset(edge: .bottom) {
                        GenerateRecipeButton(isLoading: recipeVM.isGenerating, searchText: searchQuery) { showGenerateSheet = true }
                        .frame(maxWidth: .infinity, alignment: .trailing)
                        .padding(.horizontal, 24)
                        .padding(.top, 44)
                        .padding(.bottom, 24)
                        .background {
                            LinearGradient(
                                stops: [
                                    .init(color: Color("MeshBackground").opacity(0), location: 0),
                                    .init(color: Color("MeshBackground").opacity(0.92), location: 0.45),
                                    .init(color: Color("MeshBackground"), location: 1)
                                ],
                                startPoint: .top,
                                endPoint: .bottom
                            )
                            // https://www.hackingwithswift.com/quick-start/swiftui/how-to-mask-one-view-with-another
                            .mask {
                                LinearGradient(colors: [.clear, .black], startPoint: .leading, endPoint: .trailing)
                            }
                            .ignoresSafeArea(edges: .bottom)
                            .allowsHitTesting(false)
                        }
                    }
                }
            }
            // Same prompt as picking Family on the product list without a family
            .alert("Join a family first", isPresented: $showJoinFamilyPrompt) {
                Button("Go to Families") {
                    showFamilyScreen = true
                }
                Button("Not now", role: .cancel) {
                }
            } message: {
                Text("Create or join a family to see everyone's recipes together")
            }
            .navigationDestination(isPresented: $showFamilyScreen) {
                FamilyView()
            }
        }
        // Clears the search once a recipe starts generating so the new one shows up in the full list
        .onChange(of: recipeVM.isGenerating) {
            if recipeVM.isGenerating {
                searchText = ""
            }
        }
        // Leaving the family drops back to your own recipes
        .onChange(of: familyVM.hasFamily) {
            if !familyVM.hasFamily {
                recipeVM.scope = .personal
                recipeVM.familyRecipes = []
                recipeVM.hasLoadedFamilyRecipes = false
            }
        }
        .sheet(isPresented: $showGenerateSheet) {
            
            // NOTE: Tried saving it to its own state on tap first but the sheet opened before it updated and showed nothing
            GenerateRecipeSheet(dishIdea: searchQuery)
        }
        .onAppear(){
            // Recipes store the productIds they were generated from, so the inventory has to be current

            if let user = authVM.user {
                productVM.loadProducts(for: user)
                recipeVM.loadRecipes(for: user)
                recipeVM.loadSuggestedRecipes(for: user)
                if familyVM.hasFamily {
                    recipeVM.loadFamilyRecipes(for: user)
                }
            }
        }
    }
}


// Glass to match the tab bar below it
struct GenerateRecipeButton: View {
    let isLoading: Bool
    let searchText: String
    let action: () -> Void

    // Static so the other floating buttons match it
    static let size: CGFloat = 76
    // Shorter pill so a long search doesn't look like a big slab
    private let pillHeight: CGFloat = 56
    // Longest search shown on the pill. The sheet still gets the whole thing
    private let maxShownSearchLength = 30

    var body: some View {
        let shownSearch = searchText.count > maxShownSearchLength ? searchText.prefix(maxShownSearchLength).trimmingCharacters(in: .whitespaces) + "…" : searchText

        Button(action: action) {
            Group {
                if isLoading {
                    ProgressView()
                        .frame(width: Self.size, height: Self.size)
                } else if !searchText.isEmpty {
                    // Grows into a pill while searching so it's clear what it will make
                    Label {
                        Text("Generate “\(shownSearch)”")
                            .font(.subheadline.weight(.semibold))
                            .lineLimit(1)
                    } icon: {
                        Image(systemName: "sparkles")
                            .font(.title3.weight(.semibold))
                    }
                    .padding(.horizontal, 16)
                    .frame(height: pillHeight)
                } else {
                    VStack(spacing: 4) {
                        Image(systemName: "sparkles")
                            .font(.system(size: 20, weight: .semibold))
                        Text("Generate")
                            .font(.caption.weight(.semibold))
                    }
                    .frame(width: Self.size, height: Self.size)
                }
            }
            // Glass button style only takes a tint from iOS 26.1 so the effect goes on directly
            .glassEffect(.regular.tint(Color("RecipeGlow").opacity(0.6)).interactive(), in: .capsule)
        }
        .buttonStyle(.plain)
        .disabled(isLoading)
    }
}

struct GlassCardCarousel: View{
    let recipes: [Recipe]
    // Static so the loading card can match it
    static let cardHeight: CGFloat = 280

    var body: some View {
        // Each card fills the width and the scroll snaps to one card at a time
        // https://www.hackingwithswift.com/quick-start/swiftui/how-to-make-a-scrollview-snap-with-paging-or-between-child-views
        ScrollView(.horizontal, showsIndicators: false) {
            LazyHStack(spacing: 12) {
                ForEach(recipes) { recipe in
                    NavigationLink(destination: RecipeDetailView(recipe: recipe, isSuggested: true)) {
                        SuggestedRecipeCard(recipe: recipe)
                    }
                    .containerRelativeFrame(.horizontal)
                    .frame(height: Self.cardHeight)
                }
            }
            .scrollTargetLayout()
            .padding(.vertical) // gives a bit of allowence  on each vertical side of the element to still scroll
        }
        .scrollTargetBehavior(.viewAligned)
        // The scroll view cut off the glass shadow under the cards and left a straight edge
        // https://fatbobman.com/en/snippet/preventing-scrollview-content-clipping-in-swiftui/
        .scrollClipDisabled()
        .safeAreaPadding(.horizontal, 20)
    }
}

struct GeneratedRecipeList: View {
    let searchText: String
    @EnvironmentObject var recipeVM: RecipeViewModel
    @EnvironmentObject var authVM: AuthViewModel

    @State private var feedbackRecipe: Recipe?
    @State private var editingRecipe: Recipe?
    @State private var recipeToDelete: Recipe?
    @State private var showDeleteConfirm = false

    private let gridSpacing: CGFloat = 12

    // One wide column for search results so they read like a list
    private var columns: [GridItem] {
        if searchText.isEmpty {
            return [GridItem(.flexible(), spacing: gridSpacing), GridItem(.flexible(), spacing: gridSpacing)]
        }
        return [GridItem(.flexible())]
    }

    // Checks ingredients too so searching "chicken" finds anything that uses it
    // https://www.hackingwithswift.com/quick-start/swiftui/how-to-add-a-search-bar-to-filter-your-data
    private var filteredRecipes: [Recipe] {
        if searchText.isEmpty {
            return recipeVM.visibleRecipes
        }

        return recipeVM.visibleRecipes.filter { recipe in
            let nameMatches = recipe.recipeName.localizedCaseInsensitiveContains(searchText)
            let ingredientMatches = recipe.ingredients.contains { $0.name.localizedCaseInsensitiveContains(searchText) }
            return nameMatches || ingredientMatches
        }
    }

    var body: some View {
        if !recipeVM.hasLoadedVisibleRecipes {
            ProgressView()
                .padding(48)
        } else {
            // Two columns normally so more recipes fit on screen and the photos do the talking
            // Lazy so the glass cards are only made as they scroll in. glass is heavy on the system.
            // https://www.hackingwithswift.com/quick-start/swiftui/how-to-position-views-in-a-grid-using-lazyvgrid-and-lazyhgrid
            LazyVGrid(columns: columns, spacing: gridSpacing) {
                ForEach(filteredRecipes) { recipe in
                    NavigationLink(destination: RecipeDetailView(recipe: recipe)){
                        ListGlassCard(recipe: recipe, isRow: !searchText.isEmpty)
                    }
                    // Stops the link tinting the card text blue
                    .buttonStyle(.plain)
                    .contextMenu {
                        // Ensures other family members' recipes can't be edited or deleted
                        let canModify = recipe.ownerId == nil || recipe.ownerId == authVM.user?.uid

                        if canModify {
                            Button("Edit", systemImage: "pencil") {
                                editingRecipe = recipe
                            }
                        }

                        Button("I Made This", systemImage: "fork.knife") {
                            feedbackRecipe = recipe
                        }

                        if canModify {
                            Button("Delete", systemImage: "trash", role: .destructive) {
                                recipeToDelete = recipe
                                showDeleteConfirm = true
                            }
                        }
                    }
                }
            }
            // Same 20 as the title so every edge lines up
            .padding(.horizontal, 20)
            .sheet(item: $feedbackRecipe) { recipe in
                RecipeFeedbackSheet(recipe: recipe)
            }
            .sheet(item: $editingRecipe) { recipe in
                EditRecipeSheet(recipe: recipe)
            }
            .alert("Delete this recipe?", isPresented: $showDeleteConfirm) {
                Button("Delete", role: .destructive) {
                    if let user = authVM.user {
                        if let recipe = recipeToDelete {
                            recipeVM.deleteRecipe(for: user, recipe: recipe)
                        }
                    }
                    recipeToDelete = nil
                }
                Button("Cancel", role: .cancel) {
                    recipeToDelete = nil
                }
            }
        }
    }
}

struct ListGlassCard: View {
    let recipe: Recipe
    var isRow = false
    @EnvironmentObject var productVM: ProductViewModel
    @EnvironmentObject var familyVM: FamilyViewModel

    private let imageHeight: CGFloat = 112
    private let rowImageSize: CGFloat = 96

    // position of owner in family list -> palette colour
    private var ownerColor: Color {
        let index = familyVM.familyMembers?.firstIndex { $0.member == recipe.ownerId } ?? 0
        return OwnerBadge.palette[index % OwnerBadge.palette.count]
    }

    var body: some View {
        // Falls back to the count the recipe was generated with
        let ownedCount = productVM.ownedIngredientCount(in: recipe.ingredients) ?? recipe.ingredientsUsed

        // Same card on its side for search results. Swapping the layout keeps the card's contents the same
        // https://www.hackingwithswift.com/quick-start/swiftui/how-to-dynamically-change-between-vstack-and-hstack
        let layout = isRow ? AnyLayout(HStackLayout(spacing: 0)) : AnyLayout(VStackLayout(alignment: .leading, spacing: 0))

        let imageWidth = isRow ? rowImageSize : .infinity
        let imageMinHeight = isRow ? rowImageSize : imageHeight
        // Rows let the photo grow to the text's height so there's no gap above and below it
        let imageMaxHeight = isRow ? .infinity : imageHeight

        layout {
            // Clear base sets the size and the photo sits on top, so a full size photo can't stretch the row
            Color.clear
                .frame(maxWidth: imageWidth, minHeight: imageMinHeight, maxHeight: imageMaxHeight)
                .overlay {
                    // Category icon until the image loads or when there isn't one
                    // https://www.hackingwithswift.com/quick-start/swiftui/how-to-load-a-remote-image-from-a-url
                    Group {
                        // Cached loading is iOS 27 only so older phones keep the old way
                        // https://docs.swift.org/swift-book/documentation/the-swift-programming-language/controlflow/#Checking-API-Availability
                        if #available(iOS 27, *) {
                            AsyncImage(request: recipe.imageRequest) { image in
                                image
                                    .resizable()
                                    .scaledToFill()
                            } placeholder: {
                                Image(systemName: icon(for: recipe.category))
                                    .font(.title)
                                    .foregroundStyle(.secondary)
                                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                                    .background(.fill.tertiary)
                            }
                            .asyncImageURLSession(RecipeService.imageSession)
                        } else {
                            AsyncImage(url: recipe.imageUrl) { image in
                                image
                                    .resizable()
                                    .scaledToFill()
                            } placeholder: {
                                Image(systemName: icon(for: recipe.category))
                                    .font(.title)
                                    .foregroundStyle(.secondary)
                                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                                    .background(.fill.tertiary)
                            }
                        }
                    }
                }
                .clipped()
                // clipped only crops drawing, so scaledToFill photos still stole taps from the chips above
                // https://oleb.net/2022/clipped-hit-testing/
                .contentShape(.rect)

            VStack(alignment: .leading, spacing: 8) {
                // Keeps two lines of room so short names don't make shorter cards
                Text(recipe.recipeName)
                    .font(.system(.headline, design: .serif, weight: .medium))
                    .multilineTextAlignment(.leading)
                    .lineLimit(2, reservesSpace: true)

                Spacer(minLength: 0)

                // Just time and items so the narrow card doesn't get crowded
                HStack(spacing: 12) {
                    // Prep counts too when deciding what to cook tonight
                    HStack(spacing: 4) {
                        Image(systemName: "timer")
                        Text("\(recipe.prepTime + recipe.cookTime) min")
                    }
                    .fixedSize()

                    // Icon and number set apart since the Label squeezed the number out in the narrow row during testing.
                    // Dimmer at 0 since there's nothing on hand to use
                    if ownedCount > 0 {
                        HStack(spacing: 4) {
                            Image(systemName: "checklist")
                            Text("\(ownedCount)")
                        }
                        .fixedSize()
                    } else {
                        HStack(spacing: 4) {
                            Image(systemName: "checklist")
                            Text("0")
                        }
                        .foregroundStyle(.tertiary)
                        .fixedSize()
                    }

                    // Only family recipes have an owner. Just the initial from the product list's owner badge. Bigger so it sits with the icons
                    if let ownerName = recipe.ownerName {
                        Spacer(minLength: 0)

                        Text(String(ownerName.prefix(1)).uppercased())
                            .font(.caption2.weight(.bold))
                            .foregroundStyle(.white)
                            .frame(width: 20, height: 20)
                            .background(ownerColor, in: Circle())
                    }
                }
                .frame(height: 20)
                .lineLimit(1)
                .font(.caption)
                .foregroundStyle(.secondary)
            }
            .padding(12)
        }
        // Stretches to the tallest card in the row so both line up
        // Full width too since the rows shrank to fit their titles and sat in the middle
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .clipShape(.rect(cornerRadius: 24))
        .glassEffect(.regular, in: .rect(cornerRadius: 24))
        .contentShape(.rect(cornerRadius: 24))
    }

    private func icon(for category: RecipeCategory?) -> String {
        switch category {
        case .soup: return "cup.and.heat.waves.fill"
        case .salad: return "leaf.fill"
        case .pasta: return "frying.pan.fill"
        case .handheld: return "takeoutbag.and.cup.and.straw.fill"
        case .breakfast: return "sunrise.fill"
        case .dessert: return "birthday.cake.fill"
        case .drink: return "waterbottle.fill"
        case .platedMain: return "fork.knife"
        case .general: return "menucard.fill"
        case nil: return "questionmark.square.dashed"
        }
    }
}

struct SuggestedRecipeCard: View {
    let recipe: Recipe
    var body: some View{
        cardText
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomLeading)
            // A background can't change the card's size so the filled image stays inside it
            .background {
                if #available(iOS 27, *) {
                    AsyncImage(request: recipe.imageRequest) { image in
                        image
                            .resizable()
                            .scaledToFill()
                    } placeholder: {
                        Color.clear
                    }
                    .asyncImageURLSession(RecipeService.imageSession)
                } else {
                    AsyncImage(url: recipe.imageUrl) { image in
                        image
                            .resizable()
                            .scaledToFill()
                    } placeholder: {
                        Color.clear
                    }
                }
            }
            .clipShape(.rect(cornerRadius: 24))
            .glassEffect(.regular.interactive(), in: .rect(cornerRadius: 24))
            .contentShape(.rect(cornerRadius: 24))
    }

    private var cardText: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(recipe.recipeName)
                .font(.system(.title3, design: .serif, weight: .semibold))
                .foregroundStyle(.white)
                .multilineTextAlignment(.leading)
                .lineLimit(2)
            // Super helpful resource for these types of grammar scenarios. Inflect true checks if it needs to pluralize the statement based on how many items. (1 item) vs (2 items)
            // https://developer.apple.com/videos/play/wwdc2021/10109/
            Text("Uses ^[\(recipe.ingredientsUsed) item](inflect: true)")
                .font(.subheadline)
                .foregroundStyle(.white.opacity(0.8))
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.top, 48)
        .padding(.bottom, 16)
        .padding(.horizontal, 16)
        
        // adds fade to dark so the white text reads over any photo
        .background(LinearGradient(colors: [.clear, .black.opacity(0.8)], startPoint: .top, endPoint: .bottom))
    }
}

// Same look as the scope chips on the product list
private struct RecipeScopeChip: View {
    var title: String
    var isSelected: Bool
    var isUnavailable = false

    var body: some View {
        let chip = Text(title)
            .font(.caption.weight(.semibold))
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .background {
                if isSelected {
                    Color.primary.opacity(0.15)
                } else {
                    Color.primary.opacity(0.05)
                }
            }
            .clipShape(Capsule())

        // Faded but still tappable so it can say why
        if isUnavailable {
            chip.opacity(0.45)
        } else {
            chip
        }
    }
}

#if DEBUG
#Preview(traits: .appEnvironment) {
    RecipeListView()
}

// Starts on Family so the chip and owner badges show without tapping
#Preview("In a family", traits: .appEnvironment) {
    let familyVM = FamilyViewModel(service: PreviewFamilyService())
    familyVM.family = Family(title: "Family Preview")
    familyVM.familyMembers = [FamilyMember(member: "preview-member", firstName: "Julius")]

    let recipeVM = RecipeViewModel(service: PreviewRecipeService())
    recipeVM.recipes = Recipe.previewSamples
    recipeVM.hasLoadedRecipes = true
    recipeVM.suggestedRecipes = Recipe.suggestedPreviewSamples
    recipeVM.hasLoadedSuggestedRecipes = true
    recipeVM.familyRecipes = Recipe.familyPreviewSamples
    recipeVM.hasLoadedFamilyRecipes = true
    recipeVM.scope = .family

    // These replace the default family and recipe view models from the trait
    return RecipeListView()
        .environmentObject(familyVM)
        .environmentObject(recipeVM)
}
#endif
