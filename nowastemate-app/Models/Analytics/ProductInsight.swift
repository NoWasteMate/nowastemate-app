//
//  ProductInsight.swift
//  nowastemate-app
//
//  Created by Zackary Overend on 2026-11-27.
//

import Foundation

enum ProductInsightType: String, Codable {
    case greatJob
    case arrivedDamaged
    case storedIncorrectly
    case overbought
    case spoiledEarly
    case easilyForgotten

    var title: String {
        switch self {
        case .greatJob: return "Great Job"
        case .arrivedDamaged: return "Damaged"
        case .storedIncorrectly: return "Stored Incorrectly"
        case .overbought: return "Overbought"
        case .spoiledEarly: return "Spoiled Early"
        case .easilyForgotten: return "Easily Forgotten"
        }
    }

    var message: String {
        switch self {
        case .greatJob: return "These rarely get thrown out. Keep it up!"
        case .arrivedDamaged: return "These have often arrived damaged. Check them before saving."
        case .storedIncorrectly: return "These have often gone off in storage. Try storing them somewhere else this time."
        case .overbought: return "These often get thrown out because there were more than needed. Plan a meal around them."
        case .spoiledEarly: return "These have often gone off early. Use them sooner than you'd expect."
        case .easilyForgotten: return "These often get forgotten. Try using them first."
        }
    }

    var systemIcon: String {
        switch self {
        case .greatJob: return "checkmark.circle"
        case .arrivedDamaged: return "shippingbox"
        case .storedIncorrectly: return "thermometer.snowflake"
        case .overbought: return "cart.badge.plus"
        case .spoiledEarly: return "clock.badge.exclamationmark"
        case .easilyForgotten: return "eye.slash"
        }
    }
}

enum InsightScope: String, Codable {
    case user
    case family
}

struct ProductInsight: Codable {
    // nil when there isn't enough history for a card
    let insight: ProductInsightType?
    let scope: InsightScope
}
