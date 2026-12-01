//
//  Recipe.swift
//  nowastemate-app
//
//  Created by Zackary Overend on 7/12/25.
//

import Foundation

enum RecipeCategory: String, Codable {
    case soup
    case salad
    case pasta
    case handheld
    case breakfast
    case dessert
    case drink
    case platedMain
    case general
}

enum RecipeDifficulty: String, Codable, CaseIterable {
    case easy
    case medium
    case hard
}

struct Recipe: Codable, Identifiable {
    let id: String
    let recipeName: String
    let description: String
    let prepTime: Int
    let cookTime: Int
    let servings: Int
    let difficulty: String
    let ingredientsUsed: Int
    let ingredients: [Ingredient]
    let instructions: [String]
    let createdAt: String
    let category: RecipeCategory?
    let imageUrl: URL?
    
    // Apple's example is non optional so we adapt it here for our optional imagURL
    // https://developer.apple.com/videos/play/wwdc2026/269/?time=1278
    
    var imageRequest: URLRequest? {
        guard let imageUrl else {
            return nil
        }
        return URLRequest(url: imageUrl, cachePolicy: .returnCacheDataElseLoad)
    }
}
