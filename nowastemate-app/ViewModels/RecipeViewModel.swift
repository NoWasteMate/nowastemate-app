//
//  RecipeViewModel.swift
//  nowastemate-app
//
//  Created by Zackary Overend on 7/12/25.
//


import Foundation
import SwiftUI
import FirebaseAuth
import Combine

enum RecipeScope {
    case personal
    case family
}

// https://medium.com/@minalkewat/modern-mvvm-in-swiftui-2025-the-clean-architecture-youve-been-waiting-for-72a7d576648e
// Updated to newer architecture for observable view models
@Observable
final class RecipeViewModel: ObservableObject {
    var recipes: [Recipe] = []
    var suggestedRecipes: [Recipe] = []
    // only false until the first load so reloads don't blank the list. Aligned with hasLoadedProducts now
    var hasLoadedRecipes = false
    var hasLoadedSuggestedRecipes = false
    // Spins just the Generate button
    var isGenerating = false
    var isSavingFeedback = false
    var isSavingRecipe = false
    var errorMessage: String?

    var scope: RecipeScope = .personal
    var familyRecipes: [Recipe] = []
    var hasLoadedFamilyRecipes = false

    // what Saved Recipes shows for the picked scope
    var visibleRecipes: [Recipe] {
        switch scope {
        case .personal:
            return recipes
        case .family:
            return familyRecipes
        }
    }

    var hasLoadedVisibleRecipes: Bool {
        switch scope {
        case .personal:
            return hasLoadedRecipes
        case .family:
            return hasLoadedFamilyRecipes
        }
    }

    //Lets previews (& future unit tests) pass a mock service with sample data + defaults to the .shared version for the app
    // https://www.swiftbysundell.com/articles/mocking-in-swift/
    private let service: RecipeServiceProtocol

    init(service: RecipeServiceProtocol = RecipeService.shared) {
        self.service = service
    }

    func loadRecipes(for user: User){
        service.getAllRecipes(user: user) {result in
            DispatchQueue.main.async {
                if case .success(let recipes) = result {
                    self.recipes = recipes
                    self.hasLoadedRecipes = true
                }
            }
        }
    }

    func loadFamilyRecipes(for user: User) {
        service.getFamilyRecipes(user: user) { result in
            DispatchQueue.main.async {
                switch result {
                case .success(let recipes):
                    self.familyRecipes = recipes
                    self.hasLoadedFamilyRecipes = true
                    self.errorMessage = nil
                case .failure(let error):
                    self.errorMessage = error.localizedDescription
                }
            }
        }
    }
    
    func generateRecipe(for user: User, request: GenerateRecipeRequest){
        self.isGenerating = true

        service.generateRecipe(user: user, request: request) {result in
            DispatchQueue.main.async {
                self.isGenerating = false
                if case .success = result {
                    self.loadRecipes(for: user)
                    if self.hasLoadedFamilyRecipes {
                        self.loadFamilyRecipes(for: user)
                    }
                }
            }
        }
    }

    func deleteRecipe(for user: User, recipe: Recipe) {
        service.deleteRecipe(user: user, recipeId: recipe.id) { result in
            DispatchQueue.main.async {
                switch result {
                case .success:
                    self.recipes.removeAll { $0.id == recipe.id }
                    self.familyRecipes.removeAll { $0.id == recipe.id }
                    self.errorMessage = nil
                case .failure(let error):
                    self.errorMessage = error.localizedDescription
                }
            }
        }
    }

    func loadSuggestedRecipes(for user: User) {
        service.getSuggestedRecipes(user: user) { result in
            DispatchQueue.main.async {
                switch result {
                case .success(let recipes):
                    self.suggestedRecipes = recipes
                case .failure:
                    // Empty list hides the row
                    self.suggestedRecipes = []
                }
                self.hasLoadedSuggestedRecipes = true
            }
        }
    }

    func saveSuggestedRecipe(for user: User, poolId: String) {
        service.saveSuggestedRecipe(user: user, poolId: poolId) { result in
            DispatchQueue.main.async {
                switch result {
                case .success:
                    self.loadRecipes(for: user)
                    if self.hasLoadedFamilyRecipes {
                        self.loadFamilyRecipes(for: user)
                    }
                    // Leaving the detail screen reloads suggestions before the save finishes
                    self.loadSuggestedRecipes(for: user)
                    self.errorMessage = nil
                case .failure(let error):
                    self.errorMessage = error.localizedDescription
                }
            }
        }
    }

    func addRecipeFeedback(for user: User, recipe: Recipe, request: AddRecipeFeedbackRequest, onSuccess: (() -> Void)? = nil) {
        self.isSavingFeedback = true

        service.addRecipeFeedback(user: user, recipeId: recipe.id, request: request) { result in
            DispatchQueue.main.async {
                self.isSavingFeedback = false
                switch result {
                case .success:
                    self.errorMessage = nil
                    onSuccess?()
                case .failure(let error):
                    self.errorMessage = error.localizedDescription
                }
            }
        }
    }

    func editRecipe(for user: User, recipe: Recipe, request: EditRecipeRequest, onSuccess: (() -> Void)? = nil) {
        self.isSavingRecipe = true

        service.editRecipe(user: user, recipeId: recipe.id, request: request) { result in
            DispatchQueue.main.async {
                self.isSavingRecipe = false
                switch result {
                case .success:
                    self.errorMessage = nil
                    self.loadRecipes(for: user)
                    if self.hasLoadedFamilyRecipes {
                        self.loadFamilyRecipes(for: user)
                    }
                    onSuccess?()
                case .failure(let error):
                    self.errorMessage = error.localizedDescription
                }
            }
        }
    }

    func resetRecipes() {
        recipes = []
        suggestedRecipes = []
        familyRecipes = []
        scope = .personal
        hasLoadedRecipes = false
        hasLoadedSuggestedRecipes = false
        hasLoadedFamilyRecipes = false
        isGenerating = false
        isSavingFeedback = false
        isSavingRecipe = false
        errorMessage = nil
    }
}
