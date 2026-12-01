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
            
        case .product:
            let base =
                Color("ProductBackground")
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
#Preview(traits: .appEnvironment) {
    MeshBackground(palette: .recipe)
        .ignoresSafeArea()
}
#endif
