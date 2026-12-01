//
//  MeshBackground.swift
//  nowastemate-app
//
//  Created by Zackary Overend on 2026-11-28.
//

import SwiftUI

struct MeshBackground: View {
    var palette: MeshPalette

    var body: some View {
        // Slow drifting Apple Music style background
        // https://nilcoalescing.com/blog/MeshGradientsInSwiftUI/
        TimelineView(.animation) { timeline in
            let time = timeline.date.timeIntervalSince1970
            let driftX = Float(sin(time * 0.5)) * 0.22
            let driftY = Float(cos(time * 0.4)) * 0.22

            // https://www.createwithswift.com/creating-a-mesh-gradient-in-swiftui/
            MeshGradient(width: 3, height: 3, points: [
                [0, 0], [0.5 + driftX, 0], [1, 0],
                [0, 0.5 + driftY], [0.5 + driftX, 0.5 + driftY], [1, 0.5 - driftY],
                [0, 1], [0.5 - driftX, 1], [1, 1]
            ], colors: palette.colors)
        }
    }
}

enum MeshPalette {
    case recipe
    case home
    case score(WasteRating?)
    case family
    case product

    // Asset colours so light mode stays softer than dark mode
    var colors: [Color] {
        switch self {
        case .recipe:
            let base = Color("MeshBackground")
            let glow = Color("RecipeGlow")
            let fadedGlow = Color("RecipeGlowFaded")
            return [
                base, glow, base,
                base, fadedGlow, base,
                base, base, base
            ]
          
        case .home:
            let base = Color("MeshBackground")
            let glow = Color("HomeGlow")
            let fadedGlow = Color("HomeGlowFaded")
            return [
                  base, glow, base,
                  base, fadedGlow, base,
                  base, base, base
            ]
          
        //matching same styling as above
        case .family:
            let base = Color("MeshBackground")
            let glow = Color("FamilyGlow")
            let fadedGlow = Color("FamilyGlowFaded")
            return [
                base, glow, base,
                base, fadedGlow, base,
                base, base, base
            ]

        case .score(let rating):
            let base = Color("MeshBackground")
            // No rating until enough products are marked, so it starts with Home's glow
            var glow = Color("HomeGlow")
            if let rating {
                glow = Color(rating.colorName)
            }
            let fadedGlow = glow.opacity(0.4)
            return [
                base, glow, base,
                base, fadedGlow, base,
                base, base, base
            ]

        case .product:
            let base =
                Color("MeshBackground")
            let glow = Color("ProductGlow")
            let fadedGlow = Color("ProductGlowFaded")
            return [
                base, glow, base,
                base, fadedGlow, base,
                base, base, base
            ]
        }
    }
}

#if DEBUG
#Preview("Recipe", traits: .appEnvironment) {
    MeshBackground(palette: .recipe)
        .ignoresSafeArea()
}

#Preview("Home", traits: .appEnvironment) {
    MeshBackground(palette: .home)
        .ignoresSafeArea()
}

#Preview("Score ratings", traits: .appEnvironment) {
    let ratings: [WasteRating] = [.needsWork, .fair, .good, .great, .excellent]
    VStack(spacing: 0) {
        ForEach(ratings, id: \.self) { rating in
            MeshBackground(palette: .score(rating))
                .overlay {
                    Text(rating.displayName)
                        .font(.headline)
                }
        }
    }
    .ignoresSafeArea()
}
#endif
