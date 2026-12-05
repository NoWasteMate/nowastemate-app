//
//  ProductInsightCard.swift
//  nowastemate-app
//
//  Created by Zackary Overend on 2026-11-27.
//

import SwiftUI

struct ProductInsightCard: View {
    let productInsight: ProductInsight

    @Binding var notifyDaily: Bool

    var body: some View {
        // backend sends null when there's nothing to show
        if let insight = productInsight.insight {
            VStack(alignment: .leading, spacing: 12) {
                HStack(alignment: .top, spacing: 14) {
                    Image(systemName: insight.systemIcon)
                        .font(.title)
                        .foregroundStyle(iconColor(for: insight))
                        // symbols are different widths so this keeps the titles lined up
                        .frame(width: 36)
                    VStack(alignment: .leading, spacing: 4) {
                        Text(insight.title)
                            .font(.headline)
                        if productInsight.scope == .family {
                            Text(insight.familyMessage)
                                .font(.subheadline)
                        } else {
                            Text(insight.message)
                                .font(.subheadline)
                        }
                    }
                }

                if insight == .spoiledEarly || insight == .easilyForgotten {
                    Divider()
                    if notifyDaily {
                        Text("We will add a note to your daily reminder.")
                    } else {
                        Text("Enable daily reminder to have note added")
                    }
                }
            }
            // Stops short messages making a skinny card
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(16)
            .glassEffect(.regular, in: .rect(cornerRadius: 24))
            .padding(.horizontal, 24)
        }
    }

    // Tried yellow first but it clashed with the green background
    private func iconColor(for insight: ProductInsightType) -> Color {
        if insight == .greatJob {
            return .green
        }
        return .orange
    }
}

