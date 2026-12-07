//
//  RecipeService.swift
//  nowastemate-app
//
//  Created by Zackary Overend on 7/12/25.
//

import Foundation
import FirebaseAuth


//Protocol lets previews inject a sample data service instead of calling the backend. https://developer.apple.com/videos/play/wwdc2020/10149/
// around 22mins
protocol RecipeServiceProtocol {
    func getAllRecipes(user: User, completionHandler: @escaping (Result<[Recipe], Error>) -> Void)
    func getFamilyRecipes(user: User, completionHandler: @escaping (Result<[Recipe], Error>) -> Void)
    func generateRecipe(user: User, request: GenerateRecipeRequest, completionHandler: @escaping (Result<Void, Error>) -> Void)
    func deleteRecipe(user: User, recipeId: String, completionHandler: @escaping (Result<Void, Error>) -> Void)
    func getSuggestedRecipes(user: User, completionHandler: @escaping (Result<[Recipe], Error>) -> Void)
    func saveSuggestedRecipe(user: User, poolId: String, completionHandler: @escaping (Result<Void, Error>) -> Void)
    func addRecipeFeedback(user: User, recipeId: String, request: AddRecipeFeedbackRequest, completionHandler: @escaping (Result<Void, Error>) -> Void)
    func editRecipe(user: User, recipeId: String, request: EditRecipeRequest, completionHandler: @escaping (Result<Void, Error>) -> Void)
}

struct RecipeService: RecipeServiceProtocol {
    static let shared = RecipeService()

    // Gives AsyncImage a cache big enough to keep recipe photos between scrolls, sizes from Apple's example
    //https://developer.apple.com/videos/play/wwdc2026/269/?time=1278
    static let imageSession: URLSession = {
        let configuration = URLSessionConfiguration.default
        configuration.urlCache = URLCache(
            memoryCapacity: 64 * 1024 * 1024,
            diskCapacity: 256 * 1024 * 1024)
        return URLSession(configuration: configuration)
    }()
    
    //Getting the list of recipes depending on user
    func getAllRecipes(user: User, completionHandler: @escaping (Result<[Recipe], Error>) -> Void) {
        
        user.getIDTokenForcingRefresh(true) { idToken, error in
            if let error = error {
                print(error)
                return;
            }
            let url = URL(string: "\(AppConfig.baseUrl)/getAllRecipes")!
            var request = URLRequest(url: url)
            request.httpMethod = "GET"
            request.addValue("Bearer \(idToken ?? "")", forHTTPHeaderField: "Authorization")
            request.addValue("application/json", forHTTPHeaderField: "Content-Type")
            let task = URLSession.shared.dataTask(with: request) {data, response, error in
                
                if let error = error{
                    completionHandler(.failure(error))
                    return
                }
                
                guard let httpResponse = response as? HTTPURLResponse, httpResponse.statusCode == 200,

                        let data = data else {
                    print("Failed to Load Recipes")
                    return
                    
                }
                
                
                do {
                    let recipes = try JSONDecoder().decode([Recipe].self, from: data)
                    completionHandler(.success(recipes))
                }
                
                catch {
                    print(error)
                }
            }
            task.resume()
        }
    }

    func getFamilyRecipes(user: User, completionHandler: @escaping (Result<[Recipe], Error>) -> Void) {

        user.getIDTokenForcingRefresh(true) { idToken, error in
            if let error = error {
                completionHandler(.failure(error))
                return
            }
            let url = URL(string: "\(AppConfig.baseUrl)/familyRecipes")!
            var request = URLRequest(url: url)
            request.httpMethod = "GET"
            request.addValue("Bearer \(idToken ?? "")", forHTTPHeaderField: "Authorization")

            let task = URLSession.shared.dataTask(with: request) { data, response, error in
                if let error = error {
                    completionHandler(.failure(error))
                    return
                }

                guard let httpResponse = response as? HTTPURLResponse, httpResponse.statusCode == 200,
                      let data = data else {
                    completionHandler(.failure(URLError(.badServerResponse)))
                    return
                }

                do {
                    let recipes = try JSONDecoder().decode([Recipe].self, from: data)
                    completionHandler(.success(recipes))
                } catch {
                    completionHandler(.failure(error))
                }
            }
            task.resume()
        }
    }
    
    func generateRecipe(user: User, request body: GenerateRecipeRequest, completionHandler: @escaping (Result<Void, Error>) -> Void) {
        
        user.getIDTokenForcingRefresh(true) { idToken, error in
            if let error = error {
                print(error)
                return;
            }
            let url = URL(string: "\(AppConfig.baseUrl)/generateRecipe")!
            var request = URLRequest(url: url)
            request.httpMethod = "POST"
            request.addValue("Bearer \(idToken ?? "")", forHTTPHeaderField: "Authorization")
            request.addValue("application/json", forHTTPHeaderField: "Content-Type")

            do {
                request.httpBody = try JSONEncoder().encode(body)
            } catch {
                completionHandler(.failure(error))
                return
            }

            let task = URLSession.shared.dataTask(with: request) {data, response, error in
                if let error = error{
                    completionHandler(.failure(error))
                    return
                }
                
                guard let httpResponse = response as? HTTPURLResponse, httpResponse.statusCode == 200,
                      
                        let data = data else {
                    print("Failed to Generate Recipes")
                    return
                    
                }
                
                completionHandler(.success(()))

            }
            task.resume()
        }
    }

    func deleteRecipe(user: User, recipeId: String, completionHandler: @escaping (Result<Void, Error>) -> Void) {

        user.getIDTokenForcingRefresh(true) { idToken, error in
            if let error = error {
                completionHandler(.failure(error))
                return
            }
            let url = URL(string: "\(AppConfig.baseUrl)/deleteRecipe/\(recipeId)")!
            var request = URLRequest(url: url)
            request.httpMethod = "DELETE"
            request.addValue("Bearer \(idToken ?? "")", forHTTPHeaderField: "Authorization")

            let task = URLSession.shared.dataTask(with: request) { _, response, error in
                if let error = error {
                    completionHandler(.failure(error))
                    return
                }

                guard let httpResponse = response as? HTTPURLResponse, httpResponse.statusCode == 200 else {
                    completionHandler(.failure(URLError(.badServerResponse)))
                    return
                }

                completionHandler(.success(()))
            }
            task.resume()
        }
    }

    func getSuggestedRecipes(user: User, completionHandler: @escaping (Result<[Recipe], Error>) -> Void) {

        user.getIDTokenForcingRefresh(true) { idToken, error in
            if let error = error {
                completionHandler(.failure(error))
                return
            }
            let url = URL(string: "\(AppConfig.baseUrl)/suggestedRecipes")!
            var request = URLRequest(url: url)
            request.httpMethod = "GET"
            request.addValue("Bearer \(idToken ?? "")", forHTTPHeaderField: "Authorization")

            let task = URLSession.shared.dataTask(with: request) { data, response, error in
                if let error = error {
                    completionHandler(.failure(error))
                    return
                }

                guard let httpResponse = response as? HTTPURLResponse, httpResponse.statusCode == 200,
                      let data = data else {
                    completionHandler(.failure(URLError(.badServerResponse)))
                    return
                }

                do {
                    let recipes = try JSONDecoder().decode([Recipe].self, from: data)
                    completionHandler(.success(recipes))
                } catch {
                    completionHandler(.failure(error))
                }
            }
            task.resume()
        }
    }

    func saveSuggestedRecipe(user: User, poolId: String, completionHandler: @escaping (Result<Void, Error>) -> Void) {

        user.getIDTokenForcingRefresh(true) { idToken, error in
            if let error = error {
                completionHandler(.failure(error))
                return
            }
            let url = URL(string: "\(AppConfig.baseUrl)/saveSuggestedRecipe/\(poolId)")!
            var request = URLRequest(url: url)
            request.httpMethod = "POST"
            request.addValue("Bearer \(idToken ?? "")", forHTTPHeaderField: "Authorization")

            let task = URLSession.shared.dataTask(with: request) { _, response, error in
                if let error = error {
                    completionHandler(.failure(error))
                    return
                }

                guard let httpResponse = response as? HTTPURLResponse, httpResponse.statusCode == 200 else {
                    completionHandler(.failure(URLError(.badServerResponse)))
                    return
                }

                completionHandler(.success(()))
            }
            task.resume()
        }
    }

    func addRecipeFeedback(user: User, recipeId: String, request body: AddRecipeFeedbackRequest, completionHandler: @escaping (Result<Void, Error>) -> Void) {

        user.getIDTokenForcingRefresh(true) { idToken, error in
            if let error = error {
                completionHandler(.failure(error))
                return
            }
            
            let url = URL(string: "\(AppConfig.baseUrl)/addRecipeFeedback/\(recipeId)")!
            var request = URLRequest(url: url)
            request.httpMethod = "POST"
            request.addValue("Bearer \(idToken ?? "")", forHTTPHeaderField: "Authorization")
            request.addValue("application/json", forHTTPHeaderField: "Content-Type")

            do {
                request.httpBody = try JSONEncoder().encode(body)
            } catch {
                completionHandler(.failure(error))
                return
            }

            let task = URLSession.shared.dataTask(with: request) { _, response, error in
                if let error = error {
                    completionHandler(.failure(error))
                    return
                }

                guard let httpResponse = response as? HTTPURLResponse, httpResponse.statusCode == 200 else {
                    completionHandler(.failure(URLError(.badServerResponse)))
                    return
                }

                completionHandler(.success(()))
            }
            task.resume()
        }
    }

    func editRecipe(user: User, recipeId: String, request body: EditRecipeRequest, completionHandler: @escaping (Result<Void, Error>) -> Void) {

        user.getIDTokenForcingRefresh(true) { idToken, error in
            if let error = error {
                completionHandler(.failure(error))
                return
            }

            let url = URL(string: "\(AppConfig.baseUrl)/editRecipe/\(recipeId)")!
            var request = URLRequest(url: url)
            request.httpMethod = "PUT"
            request.addValue("Bearer \(idToken ?? "")", forHTTPHeaderField: "Authorization")
            request.addValue("application/json", forHTTPHeaderField: "Content-Type")

            do {
                request.httpBody = try JSONEncoder().encode(body)
            } catch {
                completionHandler(.failure(error))
                return
            }

            let task = URLSession.shared.dataTask(with: request) { _, response, error in
                if let error = error {
                    completionHandler(.failure(error))
                    return
                }

                guard let httpResponse = response as? HTTPURLResponse, httpResponse.statusCode == 200 else {
                    completionHandler(.failure(URLError(.badServerResponse)))
                    return
                }

                completionHandler(.success(()))
            }
            task.resume()
        }
    }

}
