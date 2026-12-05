//
//  CategoryWasteView.swift
//  nowastemate-app
//
//  Created by Frederik Dahl Hansen on 16/10/2026.
//



import SwiftUI

struct CategoryWasteView: View {
    
    
    @EnvironmentObject var authVM: AuthViewModel
    @EnvironmentObject var analyticsVM: AnalyticsViewModel
    @EnvironmentObject var familyVM: FamilyViewModel
        
    @State var isFamily: Bool
    
    var body: some View {
        ZStack {
            if (isFamily){
                MeshBackground(palette: .score(analyticsVM.wasteScore?.family?.rating))
                    .ignoresSafeArea()
            } else {
                MeshBackground(palette: .score(analyticsVM.wasteScore?.user.rating))
                    .ignoresSafeArea()
            }
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    
                    Section {
                        VStack {
                            
                            Text(isFamily ? "Family Waste Overview" : "User Waste Overview")
                            //https://sarunw.com/posts/swiftui-text-font/
                                .font(.title)
                                .fontDesign(.serif)
                                .foregroundColor(Color.baseText)
                                .padding(.bottom, 20)
                                .frame(maxWidth: .infinity, alignment: .center)
                                .multilineTextAlignment(.center)
                            
                            Image(systemName: isFamily ? "person.2" : "person")
                                .resizable()
                                .scaledToFit()
                                .frame(width: 100, height: 100)
                                .frame(maxWidth: .infinity)
                                .symbolVariant(.circle)
                                .foregroundStyle(Color.baseText)
                                .padding(.bottom, 20)

                            
                            //https://www.hackingwithswift.com/forums/swiftui/swiftui-foreach-iterating-over-an-array-of-key-value-pairs/21069
                            if let categories = analyticsVM.categoryWasteResults?.sorted(by: {$0.value > $1.value}) {
                                                                
                                ForEach(categories, id: \.key) { key, value in
                                    let category = ProductCategory(rawValue: key) ?? .other

                                    HStack {
                                        Label(key.capitalized, systemImage: category.systemImage).foregroundStyle(.primary)
                                                                                
                                        Spacer()
                                        //https://www.reddit.com/r/SwiftUI/comments/wbl7vh/double_in_text_with_1_decimal/
                                        //https://www.swiftbysundell.com/articles/formatting-numbers-in-swift/
                                        let str = String(format: "%.f", value)
                                        
                                        HStack {
                                            Text("\(str)%").foregroundStyle(Color.baseText)
                                        }
                                        
                                        
                                    }
                                    .foregroundColor(Color.baseText)
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                    .padding(16)
                                    .glassEffect(.regular, in: .rect(cornerRadius: 24))
                                }
                            } else if let message = analyticsVM.categoryWasteErrorMessage {
                                Text(message)
                                    .foregroundStyle(Color.white)
                            }
                        }
                        .frame(maxWidth: .infinity, minHeight: 164)
                        
                        
                    }
                    
                }
                .padding(.horizontal, 30)
                .onAppear{
                    guard let user = authVM.user else { return }
                    if(isFamily){
                        analyticsVM.categoryWaste(for: user, familyId: familyVM.familyId)
                    } else {
                        analyticsVM.categoryWaste(for: user, familyId: nil)
                    }
                }
            }
        }
    }
}

