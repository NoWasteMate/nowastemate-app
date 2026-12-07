//
//  LaunchSplashView.swift
//  nowastemate-app
//
//  Created by Zackary Overend on 2026-12-07.
//

import SwiftUI

struct LaunchSplashView: View {

    private let logoWidth: CGFloat = 168

    var body: some View {
        ZStack {
            // Still colour instead of the moving mesh since Home's is already running underneath
            Color("MeshBackground")
                .ignoresSafeArea()

            Image("NWMLogo")
                .resizable()
                .scaledToFit()
                .frame(width: logoWidth)
                // slow breath style anim
                // https://www.hackingwithswift.com/quick-start/swiftui/how-to-create-multi-step-animations-using-phase-animators
                .phaseAnimator([1, 1.10]) { view, phase in
                    view
                        .scaleEffect(phase)
                } animation: { phase in
                    .easeIn(duration: 3)
                }
        }
    }
}

#if DEBUG
#Preview {
    LaunchSplashView()
}
#endif
