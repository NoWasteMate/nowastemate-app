//
//  EditRecipeSheet.swift
//  nowastemate-app
//
//  Created by Zackary Overend on 2026-12-04.
//

import SwiftUI

struct EditRecipeSheet: View {
    @EnvironmentObject var authVM: AuthViewModel
    @EnvironmentObject var recipeVM: RecipeViewModel
    @Environment(\.dismiss) private var dismiss

    var recipe: Recipe
    
    @State private var recipeName = ""
    @State private var description = ""
    @State private var category: RecipeCategory = .general
    @State private var prepTime = 0
    @State private var cookTime = 0
    @State private var servings = 1
    @State private var ingredients: [IngredientDraft] = []
    @State private var steps: [StepDraft] = []
    @State private var unitOptions: [String] = []

    
    // Longest prep or cook time the steppers go up to
    private let maxMinutes = 240

    var body: some View {
        // Empty rows are skipped on save so they don't count here either
        let hasName = !recipeName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        let hasIngredient = ingredients.contains { !$0.name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
        let hasStep = steps.contains { !$0.text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
        let isFormValid = hasName && hasIngredient && hasStep

        NavigationStack {
            // https://www.createwithswift.com/mastering-forms-in-swiftui-creating-and-styling/
            Form {
                Section {
                    TextField("Recipe name", text: $recipeName)
                    // https://sarunw.com/posts/swiftui-multiline-textfield/
                    TextField("Description", text: $description, axis: .vertical)
                        .lineLimit(2...4)
                    Picker("Meal", selection: $category) {
                        ForEach(RecipeCategory.allCases, id: \.self) { category in
                            Text(category.displayName)
                        }
                    }
                }

                Section {
                    Stepper("Prep \(prepTime) min", value: $prepTime, in: 0...maxMinutes, step: 5)
                    Stepper("Cook \(cookTime) min", value: $cookTime, in: 0...maxMinutes, step: 5)
                    Stepper("Serves \(servings)", value: $servings, in: 1...12)
                }

                Section("Ingredients") {
                    // https://www.swiftbysundell.com/articles/bindable-swiftui-list-elements/
                    ForEach($ingredients) { $ingredient in
                        HStack {
                            // Tried swipe to delete first but the red action clipped the section's rounded corners
                            // Borderless so tapping the row doesn't also press it
                            Button("Remove", systemImage: "minus.circle.fill") {
                                ingredients.removeAll { $0.id == ingredient.id }
                            }
                            .labelStyle(.iconOnly)
                            .foregroundStyle(.red)
                            .buttonStyle(.borderless)

                            TextField("Ingredient", text: $ingredient.name)
                            // Text instead of a number format since that only saved on leaving the field. Tapping save mid entry would lose the data.
                            TextField("Qty", text: $ingredient.quantity)
                                .keyboardType(.decimalPad)
                                .multilineTextAlignment(.trailing)
                                // Anything less than 64 would "cut off" 3 digit amounts like 200 g
                                .frame(width: 64)
                     
                            Picker("Unit", selection: $ingredient.unit) {
                                ForEach(unitOptions, id: \.self) { unit in
                                    if unit.isEmpty {
                                        Text("No unit").tag(unit)
                                    } else {
                                        Text(unit).tag(unit)
                                    }
                                }
                            }
                            .labelsHidden()
                            .pickerStyle(.menu)
                            .fixedSize()
                        }
                    }

                    Button("Add Ingredient", systemImage: "plus") {
                        ingredients.append(IngredientDraft())
                    }
                }

                Section("Steps") {
                    ForEach($steps) { $step in
                        HStack(alignment: .firstTextBaseline) {
                            Button("Remove", systemImage: "minus.circle.fill") {
                                steps.removeAll { $0.id == step.id }
                            }
                            .labelStyle(.iconOnly)
                            .foregroundStyle(.red)
                            .buttonStyle(.borderless)

                            // Worked out based on position so the numbers stay in order after a deletion!
                            if let index = steps.firstIndex(where: { $0.id == step.id }) {
                                Text("\(index + 1).")
                                    .foregroundStyle(.secondary)
                                    .monospacedDigit()
                            }
                            TextField("Step", text: $step.text, axis: .vertical)
                        }
                    }

                    Button("Add Step", systemImage: "plus") {
                        steps.append(StepDraft())
                    }
                }
            }
            // Number pad has no return key so dragging the form is the way out
            // https://sarunw.com/posts/swiftui-scrolldismisseskeyboard/
            .scrollDismissesKeyboard(.interactively)
            // Pinned above the form so a failed save is seen even when scrolled down, like the feedback sheet
            .safeAreaBar(edge: .top) {
                if let error = recipeVM.errorMessage {
                    Text(error)
                        .font(.footnote)
                        .foregroundStyle(.red)
                        .padding(.horizontal, 24)
                }
            }
            .navigationTitle("Edit Recipe")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Close", systemImage: "xmark") {
                        dismiss()
                    }
                    .disabled(recipeVM.isSavingRecipe)
                }

                ToolbarItem(placement: .confirmationAction) {
                    if recipeVM.isSavingRecipe {
                        ProgressView()
                    } else {
                        Button("Save", systemImage: "checkmark") {
                            guard let user = authVM.user else { return }

                            var savedIngredients: [Ingredient] = []
                            for draft in ingredients {
                                let name = draft.name.trimmingCharacters(in: .whitespacesAndNewlines)
                                if !name.isEmpty {
                                    // The number pad still lets through things like "1..2", those save as 1
                                    let quantity = Double(draft.quantity) ?? 1
                                    var ingredient = Ingredient(name: name, quantity: quantity, unit: draft.unit)

                                    // A renamed ingredient may not be that product anymore, so the backend matches it again here
                                    if name == draft.originalName {
                                        ingredient.productId = draft.productId
                                        ingredient.productType = draft.productType
                                    }
                                    savedIngredients.append(ingredient)
                                }
                            }

                            var savedSteps: [String] = []
                            for step in steps {
                                let text = step.text.trimmingCharacters(in: .whitespacesAndNewlines)
                                if !text.isEmpty {
                                    savedSteps.append(text)
                                }
                            }

                            let request = EditRecipeRequest(
                                recipeName: recipeName.trimmingCharacters(in: .whitespacesAndNewlines),
                                description: description.trimmingCharacters(in: .whitespacesAndNewlines),
                                prepTime: prepTime,
                                cookTime: cookTime,
                                servings: servings,
                                ingredients: savedIngredients,
                                instructions: savedSteps,
                                category: category
                            )

                            recipeVM.editRecipe(for: user, recipe: recipe, request: request) {
                                dismiss()
                            }
                        }
                        .disabled(!isFormValid)
                    }
                }
            }
        }
        // Closing mid-save would leave the spinner going with nothing to show it
        .interactiveDismissDisabled(recipeVM.isSavingRecipe)
        .onAppear {
            recipeVM.errorMessage = nil

            recipeName = recipe.recipeName
            description = recipe.description
            // Older recipes were saved before categories
            category = recipe.category ?? .general
            prepTime = recipe.prepTime
            cookTime = recipe.cookTime
            servings = recipe.servings

            ingredients = []
            for ingredient in recipe.ingredients {
                // Drops the .0 like the detail view. No grouping so 1500 isn't "1,500"
                let quantity = ingredient.quantity.formatted(.number.grouping(.never))
                ingredients.append(IngredientDraft(
                    name: ingredient.name,
                    quantity: quantity,
                    unit: ingredient.unit,
                    originalName: ingredient.name.trimmingCharacters(in: .whitespacesAndNewlines),
                    productId: ingredient.productId,
                    productType: ingredient.productType
                ))
            }

            steps = []
            for instruction in recipe.instructions {
                steps.append(StepDraft(text: instruction))
            }

            // The AI can use units outside our list like "large", so those stay pickable
            // Blank unit is for counted things like 2 eggs, same as the curated recipes
            unitOptions = ["", "g", "kg", "ml", "L", "tsp", "tbsp", "cup", "can", "pinch", "cloves", "slices"]
            for ingredient in recipe.ingredients {
                if !unitOptions.contains(ingredient.unit) {
                    unitOptions.append(ingredient.unit)
                }
            }
        }
    }
}

// Needs an id so ForEach can tell rows apart while typing and deleting
private struct IngredientDraft: Identifiable {
    let id = UUID()
    var name = ""
    var quantity = "1"
    var unit = ""
    // Kept so an unchanged ingredient still points at the product it came from
    var originalName = ""
    var productId: String?
    var productType: String?
}

private struct StepDraft: Identifiable {
    let id = UUID()
    var text = ""
}

#if DEBUG
#Preview(traits: .appEnvironment) {
    RecipeListView()
        .sheet(isPresented: .constant(true)) { EditRecipeSheet(recipe: .detailPreviewSample) }
}
#endif
