//
//  WasteOverviewView.swift
//  nowastemate-app
//
//  Created by Zackary Overend on 2026-10-16.
//

import SwiftUI

// Waste Score with the trend and usage charts. Opened from the Home score circle
struct WasteOverviewView: View {
    @EnvironmentObject var authVM: AuthViewModel
    @EnvironmentObject var analyticsVM: AnalyticsViewModel

    @State private var selectedTab: WasteOverviewTab = .waste
    @State private var showsFamily = false

    // Gap between the score, its parts and the chart
    private let sectionSpacing: CGFloat = 28
    // Without a minimum height the trend chart collapses inside the ScrollView
    private let trendMinHeight: CGFloat = 440
    // Same 60/40 split of the 100 points as the backend
    private let wasteRateMaxPoints = 60
    private let avoidableMaxPoints = 40

    // showsFamily can stay on after the family score goes away
    private var isShowingFamily: Bool {
        showsFamily && analyticsVM.wasteScore?.family != nil
    }

    var shownScore: WasteScore? {
        guard let summary = analyticsVM.wasteScore else { return nil }
        if isShowingFamily, let family = summary.family {
            return family
        }
        return summary.user
    }

    private var scopeTitle: String {
        if isShowingFamily {
            return "Family"
        }
        return "Personal"
    }

    // Same colour as the background glow so the buttons match it
    private var glowColor: Color {
        if let rating = shownScore?.rating {
            return Color(rating.colorName)
        }
        return Color("HomeGlow")
    }

    private var scoreText: String {
        guard let score = shownScore?.score else { return "—" }
        return "\(score)"
    }

    private var productsNeededText: String {
        let productsNeeded = shownScore?.productsNeeded ?? 0
        let noun = productsNeeded == 1 ? "item" : "items"
        return "Mark \(productsNeeded) more \(noun) to get your score"
    }

    private var wastedText: String {
        let wasteRate = shownScore?.wasteRate ?? 0
        let percent = Int((wasteRate * 100).rounded())
        let averageWasteRate = shownScore?.averageWasteRate ?? 0
        let averagePercent = Int((averageWasteRate * 100).rounded())
        if isShowingFamily {
            return "Your family throws out \(percent)% of its food. Our families usually throw out \(averagePercent)%"
        }
        return "You throw out \(percent)% of your food. Our users usually throw out \(averagePercent)%"
    }

    private var preventableText: String {
        let wasted = shownScore?.wasted ?? 0
        let avoidableWasted = shownScore?.avoidableWasted ?? 0
        if wasted == 0 {
            return "Nothing wasted"
        }
        return "\(avoidableWasted)/\(wasted) Preventable Products were wasted"
    }

    var body: some View {
        ZStack {
            MeshBackground(palette: .score(shownScore?.rating))
                .ignoresSafeArea()

            ScrollView {
                VStack {
                    switch selectedTab {
                    case .waste:
                        wasteTab
                    case .usage:
                        ProductUsageView(showsFamily: isShowingFamily)
                    }
                }
                .padding(.vertical, 16)
            }
            // Picker shares the nav bar's scroll edge blur
            // https://developer.apple.com/forums/thread/795159
            // https://developer.apple.com/documentation/swiftui/view/safeareabar(edge:alignment:spacing:content:)
            .safeAreaBar(edge: .top) { tabPicker }
            .safeAreaInset(edge: .bottom) {
                if analyticsVM.wasteScore?.family != nil {
                    HStack {
                        familyLeaderboardButton
                        Spacer()
                        familyToggleButton
                    }
                    .padding(.horizontal, 24)
                    .padding(.top, 44)
                    .padding(.bottom, 24)
                    .background {
                        // Same fade as Inventory since the buttons sit on both sides
                        LinearGradient(
                            stops: [
                                .init(color: Color("MeshBackground").opacity(0), location: 0),
                                .init(color: Color("MeshBackground").opacity(0.92), location: 0.45),
                                .init(color: Color("MeshBackground"), location: 1)
                            ],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                        .ignoresSafeArea(edges: .bottom)
                        .allowsHitTesting(false)
                    }
                }
            }
        }
        .navigationTitle("Waste Overview")
        // Large title tried first. On iOS 26 it scrolls under the picker bar
        .navigationBarTitleDisplayMode(.inline)
        .task { load() }
    }

    private var tabPicker: some View {
        Picker("Overview", selection: $selectedTab) {
            ForEach(WasteOverviewTab.allCases) { tab in
                Text(tab.rawValue.capitalized).tag(tab)
            }
        }
        .pickerStyle(.segmented)
        .padding(.horizontal, 16)
        .padding(.bottom, 8)
    }

    private var wasteTab: some View {
        VStack(alignment: .leading, spacing: sectionSpacing) {
            scoreBlock
                .padding(.horizontal, 16)

            // show the family trend once the backend has one
            WasteTrendView(showsFamily: isShowingFamily)
                .frame(minHeight: trendMinHeight)

            if (isShowingFamily){
                Top3CategoryWaste(isShowingFamily: true, shownScore: shownScore)
                    
            } else {
                Top3CategoryWaste(isShowingFamily: false, shownScore: shownScore)
                    
            }

        }
        // Symbols are different widths so this keeps the text the same distance from each icon
        // https://developer.apple.com/documentation/swiftui/view/labelreservediconwidth(_:)
        .labelReservedIconWidth(24)
    }

    // Icon shows whose score is on screen
    private var familyToggleButton: some View {
        Button {
            showsFamily.toggle()
        } label: {
            VStack(spacing: 4) {
                Image(systemName: isShowingFamily ? "person.2" : "person")
                    .font(.system(size: 20, weight: .semibold))
                Text(scopeTitle)
                    .font(.caption.weight(.semibold))
            }
            .frame(width: GenerateRecipeButton.size, height: GenerateRecipeButton.size)
            .glassEffect(.regular.tint(glowColor.opacity(0.6)).interactive(), in: .circle)
            // Snaps to the new icon, text and colour. The tap's glass bounce was fading the old ones over the new
            // https://www.avanderlee.com/swiftui/disable-animations-transactions/
            // https://developer.apple.com/documentation/swiftui/view/transaction(value:_:)
            .transaction(value: isShowingFamily) { transaction in
                transaction.animation = nil
            }
        }
        .buttonStyle(.plain)
    }
    
    private var familyLeaderboardButton: some View {
        NavigationLink {
            LeaderboardView()
                .navigationTitle("Family Leaderboard")
                .navigationBarTitleDisplayMode(.inline)
        }
        label: {
            VStack(spacing: 4) {
                Image(systemName: "trophy")
                    .font(.system(size: 20, weight: .semibold))
                // Shorter than "Leaderboard?" so it fits the circle
                Text("Ranking")
                    .font(.caption.weight(.semibold))
            }
            .frame(width: GenerateRecipeButton.size, height: GenerateRecipeButton.size)
            .glassEffect(.regular.tint(glowColor.opacity(0.6)).interactive(), in: .circle)
        }
        .buttonStyle(.plain)
    }

    private var scoreBlock: some View {
        VStack(alignment: .leading, spacing: sectionSpacing) {
            if let shownScore {
                scoreHeader

                if shownScore.productsNeeded == 0 {
                    VStack(alignment: .leading, spacing: 12) {
                        Text("What Makes Up Your Score?")
                            .font(.headline)
                        ScorePartTile(title: "Waste rate", systemImage: "chart.pie", detail: wastedText, points: shownScore.wasteRatePoints ?? 0, maxPoints: wasteRateMaxPoints, showsAverageMark: true)
                        ScorePartTile(title: "Preventable", systemImage: "hand.raised", detail: preventableText, points: shownScore.avoidablePoints ?? 0, maxPoints: avoidableMaxPoints)
                    }
                }
            } else if let message = analyticsVM.scoreErrorMessage {
                Text(message)
                    .font(.subheadline)
                Button("Try again") { load() }
                    .buttonStyle(.glass)
            } else {
                ProgressView()
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    // Tight spacing groups the score, band and average
    private var scoreHeader: some View {
        VStack(alignment: .leading, spacing: 4) {
            // firstTextBaseline lines the small "pts" up with the bottom of the big number
            // https://www.hackingwithswift.com/books/ios-swiftui/alignment-and-alignment-guides
            HStack(alignment: .firstTextBaseline, spacing: 4) {
                Text(scoreText)
                    .font(.system(size: 64, weight: .bold))
                    .contentTransition(.numericText(value: Double(shownScore?.score ?? 0)))
                if shownScore?.score != nil {
                    Text("pts")
                        .font(.title3)
                }
            }
            .animation(.smooth(duration: 0.8), value: shownScore?.score)

            if let productsNeeded = shownScore?.productsNeeded, productsNeeded > 0 {
                Text(productsNeededText)
                    .font(.subheadline)
            } else {
                Text(shownScore?.rating?.displayName ?? "")
                    .font(.title3.bold())
            }
        }
    }

    private func load() {
        guard let user = authVM.user else { return }
        analyticsVM.loadWasteScore(for: user)
    }
}

private enum WasteOverviewTab: String, CaseIterable, Identifiable {
    case waste
    case usage

    var id: String { rawValue }
}

// The two tiles add up to the total score
private struct ScorePartTile: View {
    var title: String
    var systemImage: String
    var detail: String
    var points: Int
    var maxPoints: Int
    var showsAverageMark = false

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .firstTextBaseline) {
                Label(title, systemImage: systemImage)
                    .font(.headline)
                Spacer()
                Text("\(points)")
                    .font(.title2.bold())
                Text("/\(maxPoints)pts")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            // Full bar means all the points, same direction as the score
            ProgressView(value: Double(points), total: Double(maxPoints))
                .tint(.primary)
                .overlay {
                    // Wasting the average rate earns half the points
                    if showsAverageMark {
                        Rectangle()
                            .frame(width: 2, height: 8)
                    }
                }
            Text(detail)
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
        .padding(16)
        .glassEffect(.regular, in: .rect(cornerRadius: 24))
    }
}

private struct Top3CategoryWaste: View {

    @EnvironmentObject var authVM: AuthViewModel
    @EnvironmentObject var analyticsVM: AnalyticsViewModel
    @EnvironmentObject var familyVM: FamilyViewModel
        
    var isShowingFamily: Bool
    //passing along the score, so i can hide the rows if needed
    var shownScore: WasteScore?

    var body: some View {
        VStack(alignment: .leading, spacing: 24) {
            
            if shownScore?.productsNeeded == 0 {
            
                Section {
                    
                    NavigationLink{
                        if (isShowingFamily){
                            CategoryWasteView(isFamily: true)
                                .navigationTitle("Family Category Waste")
                                .navigationBarTitleDisplayMode(.inline)
                        } else {
                            CategoryWasteView(isFamily: false)
                                .navigationTitle("User Category Waste")
                                .navigationBarTitleDisplayMode(.inline)
                        }
                    } label: {
                        
                        VStack(alignment: .leading, spacing: 12) {
                            
                            Text("What Category Gets Wasted Most?")
                            //https://sarunw.com/posts/swiftui-text-font/
                                .font(.headline)
                                .foregroundStyle(.primary)
                            
                            
                            //https://www.hackingwithswift.com/forums/swiftui/swiftui-foreach-iterating-over-an-array-of-key-value-pairs/21069
                            //https://stackoverflow.com/questions/57254547/limit-element-in-foreach-in-swift-ui
                            if let categories = analyticsVM.categoryWasteResults?.sorted(by: {$0.value > $1.value}) {
                                ForEach(categories.prefix(3), id: \.key) { key, value in
                                    // Same fallback to Other as decoding a Product
                                    let category = ProductCategory(rawValue: key) ?? .other
                                    HStack {
                                        Label(key.capitalized, systemImage: category.systemImage).foregroundStyle(.primary)
                                        
                                        Spacer()
                                        //https://www.reddit.com/r/SwiftUI/comments/wbl7vh/double_in_text_with_1_decimal/
                                        //https://www.swiftbysundell.com/articles/formatting-numbers-in-swift/
                                        let str = String(format: "%.f", value)
                                        
                                        HStack {
                                            Text("\(str)%").foregroundStyle(.primary)
                                        }
                                        
                                        
                                    }
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                    .padding(16)
                                    .glassEffect(.regular, in: .rect(cornerRadius: 24))
                                }
                            } else if let message = analyticsVM.categoryWasteErrorMessage {
                                Text(message)
                                    .foregroundStyle(.primary)
                            }
                            
                            Text("Tap to see Waste for all categories")
                            //https://sarunw.com/posts/swiftui-text-font/
                                .font(.footnote)
                                .foregroundStyle(.secondary)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    // Stops the link tinting the text blue
                    .buttonStyle(.plain)
                }
                
            } else {
                Text("What Category Gets Wasted Most?")
                //https://sarunw.com/posts/swiftui-text-font/
                    .font(.headline)
                    .foregroundStyle(.primary)
                
                Text("Finish marking products to see your overview")
                //https://sarunw.com/posts/swiftui-text-font/
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            
        }
        .padding(.horizontal, 16)
        .onAppear{
            guard let user = authVM.user else { return }
            
            if(isShowingFamily){
                analyticsVM.categoryWaste(for: user, familyId: familyVM.familyId)
            } else {
                analyticsVM.categoryWaste(for: user, familyId: nil)
            }
        }
    }
    
}

#if DEBUG
#Preview(traits: .appEnvironment) {
    NavigationStack {
        WasteOverviewView()
    }
}
#endif
