//
//  RecipeDetailView.swift
//  nowastemate-app
//
//  Created by Zackary Overend on 15/11/25.
//

import SwiftUI
import FirebaseAuth

struct RecipeDetailView: View {
    let recipe: Recipe
    var isSuggested = false
    @EnvironmentObject var productVM: ProductViewModel
    @EnvironmentObject var recipeVM: RecipeViewModel
    @EnvironmentObject var authVM: AuthViewModel
    @Environment(\.dismiss) private var dismiss

    @State private var showDeleteConfirm = false
    @State private var showFeedbackSheet = false
    @State private var showEditSheet = false

    // photo moves at 80% of the scroll speed
    private let imageParallaxAmount: CGFloat = 0.2

    // Other family members' recipes can't be edited or deleted
    private var isReadOnly: Bool {
        if let ownerId = recipe.ownerId {
            return ownerId != authVM.user?.uid
        }
        return false
    }

    var body: some View {
        // Reads the saved list so an edit shows straight away. Suggested recipes aren't in it so they use what was passed in
        let current = recipeVM.recipes.first { $0.id == recipe.id } ?? recipe

        ZStack {
            MeshBackground(palette: .recipe)
                .ignoresSafeArea()
            ScrollView(){
                VStack(spacing: 0) {
                    // Older recipes and failed image calls have no imageUrl
                    if let imageUrl = current.imageUrl {
                        // Same 3:4 as the generated image so the header doesn't jump when it loads
                        // https://sarunw.com/posts/how-to-resize-swiftui-image-and-keep-aspect-ratio/
                        Color.secondary.opacity(0.15)
                            .aspectRatio(3 / 4, contentMode: .fit)
                            .overlay {
                                if #available(iOS 27, *) {
                                    AsyncImage(request: current.imageRequest) { image in
                                        image
                                            .resizable()
                                            .scaledToFill()
                                    } placeholder: {
                                        Color.clear
                                    }
                                    .asyncImageURLSession(RecipeService.imageSession)
                                } else {
                                    AsyncImage(url: imageUrl) { image in
                                        image
                                            .resizable()
                                            .scaledToFill()
                                    } placeholder: {
                                        Color.clear
                                    }
                                }
                            }
                            .clipped()
                            // Photo scrolls slower than the recipe for a parallax header
                            // Based on their rotation example but uses scroll offsets instead
                            // https://www.hackingwithswift.com/books/ios-swiftui/scrollview-effects-using-visualeffect-and-scrolltargetbehavior
                            .visualEffect { content, geometry in
                                // Global minY works as the scroll offset since the header starts at the top of the screen
                                // min() ignores pulling down past the top
                                let scrollOffset = min(geometry.frame(in: .global).minY, 0)
                                return content.offset(y: -scrollOffset * imageParallaxAmount)
                            }
                    }

                    // Padding here instead of on the ScrollView so the photo goes edge to edge
                    VStack(alignment: .leading, spacing: 20) {
                        VStack(alignment: .leading, spacing: 8) {
                            Text(current.recipeName)
                                .font(.system(.largeTitle, design: .serif))
                            Text(current.description)
                                .font(.title3)

                            // Only shows tags for the viewer's own restrictions so it stays short
                            // Going through allCases keeps the tags in the same order on every recipe
                            let viewerRestrictions = authVM.userInfo?.dietaryRestrictions ?? []
                            let matchingTags = DietaryRestrictions.allCases.filter { restriction in
                                let viewerFollows = viewerRestrictions.contains(restriction)
                                let recipeIsSafe = current.dietaryRestrictions.contains(restriction)
                                return viewerFollows && recipeIsSafe
                            }
                            let tagNames = matchingTags.map { $0.tagName }
                            if !tagNames.isEmpty {
                                // Reads as "Vegan, Egg-free and Milk-free" in the user's language
                                // https://www.hackingwithswift.com/quick-start/swiftui/how-to-format-text-inside-text-views
                                Text(tagNames, format: .list(type: .and))
                                    .foregroundStyle(.secondary)
                                // Tags come from our openrouter model so they can be wrong
                                // Same info icon as the storage guidance note
                                HStack(spacing: 8) {
                                    Image(systemName: "info.circle")
                                    Text("This recipe might not fully adhere to your dietary restrictions. Always check the ingredients before cooking.")
                                }
                                .font(.footnote)
                                .foregroundStyle(.secondary)
                            }
                        }

                        HStack {
                            StatView(systemImage: "timer", value: "\(current.prepTime) min", label: "Prep")
                            StatView(systemImage: "flame", value: "\(current.cookTime) min", label: "Cook")
                            StatView(systemImage: "person.2", value: "\(current.servings)", label: "Serves")
                        }
                        .padding(.vertical, 12)
                        .frame(maxWidth: .infinity)
                        .glassEffect(.regular, in: .rect(cornerRadius: 24))

                        VStack(alignment: .leading, spacing: 8) {
                            // https://www.hackingwithswift.com/forums/swiftui/accessing-the-index-in-foreach/1334
                            // Accessing indicies in for each (there is no id for ingredients)
                            ForEach(current.ingredients.indices, id: \.self) { index in
                                let ingredient = current.ingredients[index]
                                let availability = productVM.availability(for: ingredient)
                                HStack(spacing: 8) {
                                    Image(systemName: icon(for: availability))
                                        .foregroundStyle(iconColour(for: availability))
                                        // The house is wider than the circles and pushed its name over
                                        .frame(width: 24)
                                    // Language model sends plain lowercase names like "chicken breast"
                                    Text(ingredient.name.capitalized)
                                    Spacer()
                                    // formatted() drops the trailing .0 so 200.0 shows as 200
                                    // Skips the space when there's no unit, otherwise "4 " sits out of line with the rest
                                    Text(ingredient.unit.isEmpty ? ingredient.quantity.formatted() : "\(ingredient.quantity.formatted()) \(ingredient.unit)")
                                        .opacity(0.8)
                                }
                        
                            
                            }

                        }
                        // Same inset as the step cards' padding so the icons line up with the step numbers
                        .padding(.horizontal)
                        // Extra room before the steps so the plain list doesn't run into the first card
                        .padding(.bottom, 12)

                        VStack(alignment: .leading, spacing: 12) {
                            ForEach(current.instructions.indices, id: \.self) { index in
                                StepCardView(number: index + 1, text: current.instructions[index])
                            }
                        }
                    }
                    .padding()
                    // Covers the photo as the parallax pushes it down behind the recipe
                    .background {
                        if current.imageUrl != nil {
                            Color("MeshBackground")
                        }
                    }
                }
            }
            .scrollIndicators(.hidden)
            // Photo goes under the status bar and navigation buttons
            .ignoresSafeArea(.container, edges: current.imageUrl == nil ? [] : .top)

        }
        // Stops the screen locking while someone is cooking from the recipe
        // https://developer.apple.com/forums/thread/659905
        .onAppear {
            UIApplication.shared.isIdleTimerDisabled = true
        }
        // The forum answer never shows turning it back to false but its necessary or the entire app will remain isIdleTimerDisabled
        .onDisappear {
            UIApplication.shared.isIdleTimerDisabled = false
        }
        .sheet(isPresented: $showFeedbackSheet) {
            RecipeFeedbackSheet(recipe: current)
        }
        .sheet(isPresented: $showEditSheet) {
            EditRecipeSheet(recipe: current)
        }
        .toolbar {
            // Suggested recipes only have a pool id, the backend can't find them to record feedback
            if !isSuggested {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("I Made This", systemImage: "fork.knife") {
                        showFeedbackSheet = true
                    }
                }
                if !isReadOnly {
                    // Splits it into its own glass pill so it doesn't share one with Delete
                    // https://developer.apple.com/videos/play/wwdc2025/323/
                    ToolbarSpacer(.fixed, placement: .topBarTrailing)


                    ToolbarItem(placement: .topBarTrailing) {
                        Button("Edit Recipe", systemImage: "pencil") {
                            showEditSheet = true
                        }
                    }
                }
            }
            if isSuggested {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Save Recipe", systemImage: "bookmark") {
                        if let user = authVM.user {
                            recipeVM.saveSuggestedRecipe(for: user, poolId: current.id)
                        }
                        dismiss()
                    }
                }
            } else if !isReadOnly {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Delete Recipe", systemImage: "trash", role: .destructive) {
                        showDeleteConfirm = true
                    }
                    // Attached to the button so iOS 26 shows it as a popover from the trash icon
                    // https://useyourloaf.com/blog/swiftui-confirmation-dialogs/
                    .confirmationDialog("Delete this recipe?", isPresented: $showDeleteConfirm, titleVisibility: .visible) {
                        Button("Delete", role: .destructive) {
                            if let user = authVM.user {
                                recipeVM.deleteRecipe(for: user, recipe: current)
                            }
                            dismiss()
                        }
                    }
                }
            }
        }
    }

    private func icon(for availability: IngredientAvailability) -> String {
        switch availability {
        case .owned: return "checkmark.circle.fill"
        case .familyOwned: return "house.fill"
        case .missing: return "xmark.circle"
        case .unknown: return "circle.dotted"
        }
    }

    private func iconColour(for availability: IngredientAvailability) -> Color {
        switch availability {
        case .owned, .familyOwned: return .green
        case .missing: return .secondary
        case .unknown: return .secondary.opacity(0.6)
        }
    }
}

private struct StatView: View {
    var systemImage: String
    var value: String
    var label: String

    var body: some View {
        VStack(spacing: 4) {
            Image(systemName: systemImage)
                .font(.title3)
            Text(value)
                .font(.subheadline.bold())
            Text(label)
                .font(.caption)
                .opacity(0.7)
        }
        .frame(maxWidth: .infinity)
    }
}

private struct StepCardView: View {
    var number: Int
    var text: String

    // Ticked off while cooking
    @State private var isDone = false

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: isDone ? "checkmark.circle.fill" : "\(number).circle")
                .font(.title2)
            VStack(alignment: .leading, spacing: 4) {
                Text("Step \(number)")
                    .font(.caption.bold())
                    .textCase(.uppercase)
                    .opacity(0.7)
                Text(text)
                    .lineSpacing(4)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding()
        // Done steps fade back so the next one stands out
        .opacity(isDone ? 0.4 : 1)
        .glassEffect(.regular, in: .rect(cornerRadius: 24))
        .onTapGesture {
            isDone.toggle()
        }
    }
}

#if DEBUG
#Preview(traits: .appEnvironment) {
    // NavigationStack so the toolbar shows up
    NavigationStack {
        RecipeDetailView(recipe: .detailPreviewSample)
    }
}

#Preview("Family member's recipe", traits: .appEnvironment) {
    var recipe = Recipe.detailPreviewSample
    recipe.ownerId = "preview-member"
    recipe.ownerName = "Julius"

    return NavigationStack {
        RecipeDetailView(recipe: recipe)
    }
}
#endif
