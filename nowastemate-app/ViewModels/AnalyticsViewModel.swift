//
//  AnalyticsViewModel.swift
//  nowastemate-app
//
//  Created by Julius Nillo on 2026-10-11.
//

// references: https://developer.apple.com/documentation/combine/published

import Foundation
import FirebaseAuth
import Combine

class AnalyticsViewModel: ObservableObject {
    @Published var wasteTrend: WasteTrend?
    @Published var selectedPeriod: TrendPeriod = .week
    @Published var isLoading = false
    @Published var errorMessage: String?
    
    @Published var productUsage: ProductUsage?
    @Published var selectedUsageWindow: Int? = 30
    @Published var isLoadingUsage = false
    @Published var usageErrorMessage: String?

    @Published var wasteScore: WasteScoreSummary?
    @Published var isLoadingScore = false
    @Published var scoreErrorMessage: String?
    
    @Published var categoryWasteResults: [String: Double]?
    @Published var categoryWasteErrorMessage: String?
    
    @Published var familyLeaderboard: [LeaderboardFamilyMember]?
    @Published var familyLeaderboardErrorMessage: String?
    
    @Published var wasteRisks: [ProductWasteRisk] = []
    
    // tracking to see each request if it is older then that gets ignored
    private var usageRequestId = 0
    private var scoreRequestId = 0
    private var trendRequestId = 0
    private var riskRequestId = 0
    // which scope the current chart belongs to
    private var trendIsFamily = false
    
    // 6 weeks / 6 months
    let periods = 6
    
    private let service : AnalyticsServiceProtocol
    
    init(service: AnalyticsServiceProtocol = AnalyticsService.shared) {
        self.service = service
    }
    
    func userWasteOvertime(for user: User, period: TrendPeriod, family: Bool) {
        trendRequestId += 1
        let requestId = trendRequestId
        
        // personal chart never sit under a family headline
        if family != trendIsFamily { wasteTrend = nil }
        trendIsFamily = family
        
        isLoading = true
        errorMessage = nil
        
        service.getUserWasteOvertime(user: user, period: period, periods: periods, family: family) { result in
            
            guard period == self.selectedPeriod else { return }
            
            guard requestId == self.trendRequestId else { return }
            
            self.isLoading = false
            
            switch result {
            case .success(let trend):
                self.wasteTrend = trend
            case .failure(let error):
                self.errorMessage = error.localizedDescription
            }
        }
    }
    
    func productUsageOverview(for user: User, days: Int?, family: Bool) {
        loadProductUsage(days : days) { completion in
            self.service.getProductUsageOverview(user: user, days: days, family: family, completionHandler: completion)
        }
    }
    
    func loadProductUsage(days : Int?, fetch: (@escaping (Result<ProductUsage, Error>) -> Void) -> Void) {
        usageRequestId += 1
        let requestId = usageRequestId
        
        // clearing the old chart so new window never labels previous window's data
        productUsage = nil
        usageErrorMessage = nil
        isLoadingUsage = true
        
        fetch { result in
            guard requestId == self.usageRequestId else { return }
            self.isLoadingUsage = false
            
            switch result {
            case .success(let usage):
                self.productUsage = usage
            case.failure(let error):
                self.usageErrorMessage = error.localizedDescription
            }
        }
    }

    // old score stays up while refetching so the Home circle doesn't flash empty
    func loadWasteScore(for user: User) {
        scoreRequestId += 1
        let requestId = scoreRequestId

        isLoadingScore = true
        scoreErrorMessage = nil

        service.getWasteScore(user: user) { result in
            guard requestId == self.scoreRequestId else { return }
            self.isLoadingScore = false

            switch result {
            case .success(let summary):
                self.wasteScore = summary
            case .failure(let error):
                self.scoreErrorMessage = error.localizedDescription
            }
        }
    }
    
    // clear it like ProductViewModel.resetProducts()
    func resetAnalytics() {
        wasteTrend = nil
        selectedPeriod = .week
        isLoading = false
        errorMessage = nil
        usageRequestId += 1
        trendRequestId += 1
        trendIsFamily = false
        usageRequestId += 1
        productUsage = nil
        selectedUsageWindow = 30
        isLoadingUsage = false
        usageErrorMessage = nil
        scoreRequestId += 1
        wasteScore = nil
        isLoadingScore = false
        scoreErrorMessage = nil
        riskRequestId += 1
        wasteRisks = []
        categoryWasteResults = nil
        categoryWasteErrorMessage = nil
    }
    
    func categoryWaste(for user: User, familyId: String?) {
        
        service.getCategoryWaste(user: user, familyId: familyId) { result in
            switch result {
            case .success(let wasteStats):
                
                DispatchQueue.main.async {
                    self.categoryWasteResults = wasteStats
                }
            case .failure(let error):
                DispatchQueue.main.async {
                    self.categoryWasteErrorMessage = error.localizedDescription
                }
            }
        }
    }
    
    func loadWasteRisks(for user: User, family: Bool) {
        riskRequestId += 1
        let requestId = riskRequestId

        service.getWasteRisks(user: user, family: family) { result in
            guard requestId == self.riskRequestId else { return }

            switch result {
            case .success(let risks):
                self.wasteRisks = risks
            case .failure(let error):
                // Rows just show no icon when this fails
                print(error)
                self.wasteRisks = []
            }
        }
    }
    
    // Hands the answer straight back since only Add Product needs it
    func productInsight(for user: User, productType: String, completion: @escaping (ProductInsight?) -> Void) {
        service.getProductInsight(user: user, productType: productType) { result in
            switch result {
            case .success(let insight):
                completion(insight)
            case .failure(let error):
                // Just no card when this fails
                print(error)
                completion(nil)
            }
        }
    }
    
    func familyLeaderboard(for user: User){
        service.getFamilyLeaderboard(user: user) { result in
            switch result {
            case .success(let leaderboard):
                DispatchQueue.main.async {
                    self.familyLeaderboard = leaderboard
                }
            case .failure(let error):
                DispatchQueue.main.async {
                    self.familyLeaderboardErrorMessage = error.localizedDescription
                }
            }
        }
    }
    
    func pickedProduce(for user: User, produceItem: ProduceItem){
        service.postPickedProduce(user: user, produceItem: produceItem) { result in
            switch result {
            //using wildcard since we dont need the value it brings https://docs.swift.org/latest/documentation/the-swift-programming-language/patterns/
            //suggested by xcode to silence warning
            case .success(_):
                DispatchQueue.main.async {
                    //no action needed
                }
            case .failure(let error):
                DispatchQueue.main.async {
                    self.errorMessage = error.localizedDescription
                }
            }
        }
    }
    
    
    
}
