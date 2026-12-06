//
//  User.swift
//  nowastemate-app
//
//  Created by Frederik Dahl Hansen on 08/09/2026.
//

struct UserInfo: Codable {
    var email: String
    var firstName: String
    var lastName: String
    var dietaryRestrictions: [DietaryRestrictions]
    var notificationDays: Int?
    var notificationHour: Int?
}
//https://www.reddit.com/r/BlossomBuild/comments/1nr1frc/make_your_swift_enums_identifiable/
enum DietaryRestrictions: String, Codable, CaseIterable, Identifiable {
    
    var id: String { rawValue }
    
    case egg = "Egg"
    case fish = "Fish"
    case keto = "Keto"
    case milk = "Milk"
    case mustard = "Mustard"
    case paleo = "Paleo"
    case peanut = "Peanut"
    case pescetarian = "Pescetarian"
    case raw = "Raw"
    case shellfish = "Shellfish"
    case soy = "Soy"
    case sugar = "Sugar"
    case sulphite = "Sulphite"
    case tree_nut = "Tree Nut"
    case vegan = "Vegan"
    case vegetarian = "Vegetarian"
    case wheat = "Wheat"
    
    var tagName: String {
        switch self {
        case .egg: return "Egg-free"
        case .fish: return "Fish-free"
        case .keto: return "Keto"
        case .milk: return "Milk-free"
        case .mustard: return "Mustard-free"
        case .paleo: return "Paleo"
        case .peanut: return "Peanut-free"
        case .pescetarian: return "Pescetarian"
        case .raw: return "Raw"
        case .shellfish: return "Shellfish-free"
        case .soy: return "Soy-free"
        case .sugar: return "Sugar-free"
        case .sulphite: return "Sulphite-free"
        case .tree_nut: return "Tree nut-free"
        case .vegan: return "Vegan"
        case .vegetarian: return "Vegetarian"
        case .wheat: return "Wheat-free"
        }
    }

}
