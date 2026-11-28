//
//  AnalyticsService.swift
//  nowastemate-app
//
//  Created by Julius Nillo on 2026-10-11.
//

// References:
// https://gurjit-singh.medium.com/how-to-use-completion-handler-in-swift-d1c26b30c67
// https://developer.apple.com/documentation/dispatch/dispatchqueue/main
// https://firebase.google.com/docs/auth/admin/verify-id-tokens
// https://developer.apple.com/documentation/foundation/url/appendingpathcomponent(_:)
// https://developer.apple.com/documentation/foundation/urlcomponents
// https://developer.apple.com/documentation/foundation/urlqueryitem
// https://developer.apple.com/documentation/foundation/httpurlresponse/statuscode
// https://developer.apple.com/documentation/foundation/jsondecoder/datedecodingstrategy
// https://developer.apple.com/documentation/foundation/localizederror
// https://developer.apple.com/videos/play/wwdc2020/10149/

import Foundation
import FirebaseAuth

enum AnalyticsError: LocalizedError {
    case unauthorized
    case failed
    
    var errorDescription: String? {
        switch self {
        case .unauthorized: return "Please sign in again"
        case .failed: return "Couldn't load your analytics, try again"
        }
    }
}

// Protocol lets previews inject sample data instead of calling backend
protocol AnalyticsServiceProtocol {
    func getUserWasteOvertime(user: User, period: TrendPeriod, periods: Int, family: Bool, completionHandler: @escaping (Result<WasteTrend, Error>) -> Void)
    
    func getProductUsageOverview(user: User, days: Int?, family: Bool, completionHandler: @escaping (Result<ProductUsage, Error>) -> Void)

    func getWasteScore(user: User, completionHandler: @escaping (Result<WasteScoreSummary, Error>) -> Void)
    
    func getCategoryWaste(user: User, familyId: String?, completionHandler: @escaping (Result<[String: Double], Error>) -> Void)
    
    func getFamilyLeaderboard(user: User, completionHandler: @escaping (Result<[LeaderboardFamilyMember], Error>) -> Void)
    
    func getWasteRisks(user: User, family: Bool, completionHandler: @escaping (Result<[ProductWasteRisk], Error>) -> Void)
    
    func getProductInsight(user: User, productType: String, completionHandler: @escaping (Result<ProductInsight, Error>) -> Void)
    
    func postPickedProduce(user: User, produceItem: ProduceItem, completionHandler: @escaping (Result<ProduceItem, Error>) -> Void)
    
}

struct AnalyticsService: AnalyticsServiceProtocol {
    static let shared = AnalyticsService()
    
    // Get method
    func getUserWasteOvertime(user: User, period: TrendPeriod, periods: Int, family: Bool, completionHandler: @escaping (Result<WasteTrend, Error>) -> Void) {
        user.getIDTokenForcingRefresh(true) { idToken, error in
            if let error = error {
                print(error)
                DispatchQueue.main.async { completionHandler(.failure(error)) }
                return
            }
            
            // URLComponents builds the query string instead of hand-interpolating it
            var components = URLComponents(url: AppConfig.baseUrl.appendingPathComponent("analytics/wasteTrend"), resolvingAgainstBaseURL: false)
            var items = [
                URLQueryItem(name: "period", value: period.rawValue),
                URLQueryItem(name: "periods", value: String(periods))
            ]
            
            // the server finds the user is in a family
            if family { items.append(URLQueryItem(name : "family", value: "true"))}
            components?.queryItems = items
            
            guard let url = components?.url else {
                DispatchQueue.main.async { completionHandler(.failure(URLError(.badURL))) }
                return
            }
            
            var request = URLRequest(url: url)
            request.httpMethod = "GET"
            request.addValue("Bearer \(idToken ?? "")", forHTTPHeaderField: "Authorization")
            
            let task = URLSession.shared.dataTask(with: request) { data, response, error in
                guard let data = data, error == nil else {
                    DispatchQueue.main.async {
                        completionHandler(.failure(error ?? URLError(.badServerResponse)))
                    }
                    return
                }
                
                let statusCode = (response as? HTTPURLResponse)?.statusCode ?? 0
                guard statusCode == 200 else {
                    print("getUserWasteOvertime failed: \(statusCode)")
                    let failure: AnalyticsError = (statusCode == 401 || statusCode == 403) ? .unauthorized : .failed
                    DispatchQueue.main.async { completionHandler(.failure(failure)) }
                    return
                }
                
                do {
                    // Backend sends periodStart with an offset, e.g. 2026-10-05T00:00:00-04:00
                    let decoder = JSONDecoder()
                    decoder.dateDecodingStrategy = .iso8601
                    let trend = try decoder.decode(WasteTrend.self, from: data)
                    DispatchQueue.main.async { completionHandler(.success(trend)) }
                } catch {
                    // Pass decode errors on so a bad date shows an error instead of an empty chart
                    print(error)
                    DispatchQueue.main.async { completionHandler(.failure(error)) }
                }
            }
            task.resume()
        }
    }
    
    func getProductUsageOverview(user: User, days: Int?, family: Bool, completionHandler: @escaping (Result<ProductUsage, any Error>) -> Void) {
        user.getIDTokenForcingRefresh(true) { idToken, error in
            if let error = error {
                print(error)
                DispatchQueue.main.async {
                    completionHandler(.failure(error))
                }
                return
            }
            
            var components = URLComponents(url: AppConfig.baseUrl.appendingPathComponent("analytics/productUsage"), resolvingAgainstBaseURL: false)
            
            var items: [URLQueryItem] = []
            if let days { items.append(URLQueryItem(name: "days", value: String(days)))}
            if family {items.append(URLQueryItem(name: "family", value: "true"))}
            components?.queryItems = items.isEmpty ? nil : items
            
            guard let url = components?.url else {
                DispatchQueue.main.async{
                    completionHandler(.failure(URLError(.badURL)))
                }
                return
            }
            
            var request = URLRequest(url: url)
            request.httpMethod = "GET"
            request.addValue("Bearer \(idToken ?? "")", forHTTPHeaderField: "Authorization")
            
            let task = URLSession.shared.dataTask(with: request) { data, response, error in
                guard let data = data, error == nil else {
                    DispatchQueue.main.async {
                        completionHandler(.failure(error ?? URLError(.badServerResponse)))
                    }
                    return
                }
                let statusCode = (response as? HTTPURLResponse)?.statusCode ?? 0
                guard statusCode == 200 else {
                    print("getProductUsageOverview failed: \(statusCode)")
                    let failure: AnalyticsError = (statusCode == 401 || statusCode == 403) ? .unauthorized : .failed
                    DispatchQueue.main.async { completionHandler(.failure(failure)) }
                    return
                }
                
                do {
                    let usage = try JSONDecoder().decode(ProductUsage.self, from: data)
                    DispatchQueue.main.async { completionHandler(.success(usage)) }
                } catch {
                    print(error)
                    DispatchQueue.main.async { completionHandler(.failure(error)) }
                }
            }
            task.resume()
        }
    }

    func getWasteScore(user: User, completionHandler: @escaping (Result<WasteScoreSummary, Error>) -> Void) {
        user.getIDTokenForcingRefresh(true) { idToken, error in
            if let error = error {
                print(error)
                DispatchQueue.main.async {
                    completionHandler(.failure(error))
                }
                return
            }

            let url = AppConfig.baseUrl.appendingPathComponent("analytics/wasteScore")
            var request = URLRequest(url: url)
            request.httpMethod = "GET"
            request.addValue("Bearer \(idToken ?? "")", forHTTPHeaderField: "Authorization")

            let task = URLSession.shared.dataTask(with: request) { data, response, error in
                guard let data = data, error == nil else {
                    DispatchQueue.main.async {
                        completionHandler(.failure(error ?? URLError(.badServerResponse)))
                    }
                    return
                }
                let statusCode = (response as? HTTPURLResponse)?.statusCode ?? 0
                guard statusCode == 200 else {
                    print("getWasteScore failed: \(statusCode)")
                    let failure: AnalyticsError = (statusCode == 401 || statusCode == 403) ? .unauthorized : .failed
                    DispatchQueue.main.async { completionHandler(.failure(failure)) }
                    return
                }

                do {
                    let summary = try JSONDecoder().decode(WasteScoreSummary.self, from: data)
                    DispatchQueue.main.async { completionHandler(.success(summary)) }
                } catch {
                    print(error)
                    DispatchQueue.main.async { completionHandler(.failure(error)) }
                }
            }
            task.resume()
        }
    }
    
    func getCategoryWaste(user: User, familyId: String?, completionHandler: @escaping (Result<[String: Double], Error>) -> Void){
        user.getIDTokenForcingRefresh(true) { idToken, error in
          if let error = error {
            print(error)
            DispatchQueue.main.async { completionHandler(.failure(error)) }
            return;
          }
            
            //declare to be set later
            let url: URL
            
            if let familyId {
                url = URL(string: "\(AppConfig.baseUrl)/analytics/categoryWaste?familyId=\(familyId)")!
            } else {
                url = URL(string: "\(AppConfig.baseUrl)/analytics/categoryWaste")!
            }
            
            var request = URLRequest(url: url)
            request.httpMethod = "GET"
            request.addValue("Bearer \(idToken ?? "")", forHTTPHeaderField: "Authorization")
            
            let task = URLSession.shared.dataTask(with: request) {data, _, error in
                guard let data = data, error == nil else {
                    DispatchQueue.main.async { completionHandler(.failure(error ?? URLError(.badServerResponse))) }
                    return
                }
                do {
                    let wasteStats = try JSONDecoder().decode([String: Double].self, from: data)
                              completionHandler(.success(wasteStats))
                }
                
                catch {
                    print(error)
                    completionHandler(.failure(error))
                }
            }
            task.resume()

        }
        
    }
    
    func getFamilyLeaderboard(user: User, completionHandler: @escaping (Result<[LeaderboardFamilyMember], Error>) -> Void){
        user.getIDTokenForcingRefresh(true) { idToken, error in
          if let error = error {
            print(error)
            return;
          }
            let url = URL(string: "\(AppConfig.baseUrl)/analytics/familyLeaderboard")!
            var request = URLRequest(url: url)
            request.httpMethod = "GET"
            request.addValue("Bearer \(idToken ?? "")", forHTTPHeaderField: "Authorization")
            
            let task = URLSession.shared.dataTask(with: request) {data, _, error in
                guard let data = data, error == nil else {
                    return
                }
                do {
                    let members = try JSONDecoder().decode([LeaderboardFamilyMember].self, from: data)
                            print(members)
                              completionHandler(.success(members))
                }
                
                catch {
                    print(error)
                    completionHandler(.failure(error))
                }
            }
            task.resume()

        }
        
    }
    
    func getWasteRisks(user: User, family: Bool, completionHandler: @escaping (Result<[ProductWasteRisk], Error>) -> Void) {
        user.getIDTokenForcingRefresh(true) { idToken, error in
            if let error = error {
                print(error)
                DispatchQueue.main.async { completionHandler(.failure(error)) }
                return
            }
            
            var components = URLComponents(url: AppConfig.baseUrl.appendingPathComponent("analytics/wasteRisk"), resolvingAgainstBaseURL: false)
            if family { components?.queryItems = [URLQueryItem(name: "family", value: "true")] }
            
            guard let url = components?.url else {
                DispatchQueue.main.async { completionHandler(.failure(URLError(.badURL))) }
                return
            }
            
            var request = URLRequest(url: url)
            request.httpMethod = "GET"
            request.addValue("Bearer \(idToken ?? "")", forHTTPHeaderField: "Authorization")
            
            let task = URLSession.shared.dataTask(with: request) { data, response, error in
                guard let data = data, error == nil else {
                    DispatchQueue.main.async { completionHandler(.failure(error ?? URLError(.badServerResponse))) }
                    return
                }
                
                let statusCode = (response as? HTTPURLResponse)?.statusCode ?? 0
                guard statusCode == 200 else {
                    print("getWasteRisks failed: \(statusCode)")
                    let failure: AnalyticsError = (statusCode == 401 || statusCode == 403) ? .unauthorized : .failed
                    DispatchQueue.main.async { completionHandler(.failure(failure)) }
                    return
                }
                
                do {
                    let risks = try JSONDecoder().decode([ProductWasteRisk].self, from: data)
                    DispatchQueue.main.async { completionHandler(.success(risks)) }
                } catch {
                    print(error)
                    DispatchQueue.main.async { completionHandler(.failure(error)) }
                }
            }
            task.resume()
        }
    }
    
    func getProductInsight(user: User, productType: String, completionHandler: @escaping (Result<ProductInsight, Error>) -> Void) {
        // No forced refresh since this runs every time a Product Type gets matched as well
        user.getIDTokenForcingRefresh(false) { idToken, error in
            if let error = error {
                print(error)
                DispatchQueue.main.async { completionHandler(.failure(error)) }
                return
            }
            
            var components = URLComponents(url: AppConfig.baseUrl.appendingPathComponent("analytics/productInsights"), resolvingAgainstBaseURL: false)
            components?.queryItems = [URLQueryItem(name: "productType", value: productType)]
            
            guard let url = components?.url else {
                DispatchQueue.main.async { completionHandler(.failure(URLError(.badURL))) }
                return
            }
            
            var request = URLRequest(url: url)
            request.httpMethod = "GET"
            request.addValue("Bearer \(idToken ?? "")", forHTTPHeaderField: "Authorization")
            
            let task = URLSession.shared.dataTask(with: request) { data, response, error in
                guard let data = data, error == nil else {
                    DispatchQueue.main.async { completionHandler(.failure(error ?? URLError(.badServerResponse))) }
                    return
                }
                
                let statusCode = (response as? HTTPURLResponse)?.statusCode ?? 0
                guard statusCode == 200 else {
                    print("getProductInsight failed: \(statusCode)")
                    var failure = AnalyticsError.failed
                    if statusCode == 401 || statusCode == 403 {
                        failure = .unauthorized
                    }
                    DispatchQueue.main.async { completionHandler(.failure(failure)) }
                    return
                }
                
                do {
                    let insight = try JSONDecoder().decode(ProductInsight.self, from: data)
                    DispatchQueue.main.async { completionHandler(.success(insight)) }
                } catch {
                    print(error)
                    DispatchQueue.main.async { completionHandler(.failure(error)) }
                }
            }
            task.resume()
        }
    }
    
    func postPickedProduce(user: User, produceItem: ProduceItem, completionHandler: @escaping (Result<ProduceItem, Error>) -> Void){
        print("service called")
        //logic for API call
        user.getIDTokenForcingRefresh(true) { idToken, error in
          if let error = error {
            print(error)
            return;
          }
            let url = URL(string: "\(AppConfig.baseUrl)/analytics/pickedProduce")!
            var request = URLRequest(url: url)
            request.httpMethod = "POST"
            request.addValue("Bearer \(idToken ?? "")", forHTTPHeaderField: "Authorization")
            //https://codesignal.com/learn/courses/basics-of-http-requests-with-swift/lessons/sending-data-with-post-requests-in-swift
            request.addValue("application/json", forHTTPHeaderField: "Content-Type")
            
            
            let encoder = JSONEncoder()
            do {
                request.httpBody = try encoder.encode(produceItem)
            } catch {
                print("Failed to encode object: \(error)")
                return
            }
            
            let task = URLSession.shared.dataTask(with: request) {data, _, error in
                guard let data = data, error == nil else {
                    return
                }
                do {
                    let response = try JSONSerialization.jsonObject(with: data, options: .allowFragments)
                    print(response)
                }
                
                catch {
                    print(error)
                    
                }
                
                completionHandler(.success(produceItem))
                
            }
            task.resume()
        }
    }
    
}
