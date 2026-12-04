//
//  EditRecipeRequest.swift
//  nowastemate-app
//
//  Created by Zackary Overend on 2026-12-04.
//

import Foundation

struct EditRecipeRequest: Codable {

    var recipeName: String
    var description: String
    var prepTime: Int
    var cookTime: Int
    var servings: Int
    var ingredients: [Ingredient]
    var instructions: [String]
    var category: RecipeCategory

}
