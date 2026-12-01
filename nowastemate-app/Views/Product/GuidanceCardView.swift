//
//  GuidanceCardView.swift
//  nowastemate-app
//
//  Created by Frederik Dahl Hansen on 29/11/2026.
//

import SwiftUI

struct GuidanceCardView: View {
    
    var productType: ProductType
    
    @State private var showGuidance: Bool = false
    
    var body: some View {
        
        VStack (alignment: .leading ,spacing: 10){
            HStack (spacing: 8){
                
                Button {
                    //flip the state each time it is pressed
                    withAnimation {
                        showGuidance.toggle()
                    }
                }
                label: {
                    
                    Image(systemName: "leaf")
                        .font(.title)
                        .foregroundStyle(Color.baseText)
                        .frame(width: 36)
                    
                    
                    Text("Storage Guidance")
                        .font(.headline)
                        .foregroundStyle(Color.baseText)
                    
                    Spacer()
                    
                    Image(systemName: showGuidance ? "arrow.down" : "arrow.right")
                        .font(.subheadline)
                        .foregroundStyle(Color.baseText)
                        .frame(width: 36)
                }
            }
            //https://www.hackingwithswift.com/quick-start/swiftui/how-to-add-and-remove-views-with-a-transition
            //show content once they click the icon
            if (showGuidance){
                
                Divider().transition(.scale)
                
                VStack (alignment: .leading, spacing: 4) {
                    if (productType.pantryGuidance != nil) {
                        Text("Pantry: \(productType.pantryGuidance ?? "No Guidance Available")")
                            .font(.subheadline).bold()
                            .foregroundStyle(Color.baseText)
                        if (productType.pantryTips != nil) {
                            Text("Tip: \(productType.pantryTips ?? "No Tip available")")
                                .font(.footnote)
                                .foregroundStyle(Color.baseText)
                        }
                        
                    }
                }.transition(.scale)
                
                VStack (alignment: .leading, spacing: 4) {
                    
                    if (productType.fridgeGuidance != nil) {
                        Text("Fridge: \(productType.fridgeGuidance ?? "No Guidance Available")")
                            .font(.subheadline).bold()
                            .foregroundStyle(Color.baseText)
                        
                        if (productType.fridgeTips != nil) {
                            Text("Tip: \(productType.fridgeTips ?? "No Tip available")")
                                .font(.footnote)
                                .foregroundStyle(Color.baseText)
                        }
                    }
                }.transition(.scale)
                
                Divider().transition(.scale)
                
                VStack (alignment: .leading) {
                    HStack (spacing: 8) {
                        Image(systemName: "info.circle")
                            .font(.footnote)
                            .foregroundStyle(Color.baseText)
                            .frame(width: 36)
                        
                        
                        Text("Estimates based on regular produce by the FSIS. Organic produce may have shorter lifespan.")
                            .font(.caption2)
                            .foregroundStyle(Color.gray)
                    }
                }.transition(.scale)
            }
        }
        //using same design as ProductInsightCard to ensure we match
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
        .glassEffect(.regular, in: .rect(cornerRadius: 24))
        .padding(.horizontal, 24)
        }
    
}

#Preview {
    GuidanceCardView(productType: ProductType(key: "Apple", name: "Apple", synonyms: ["Apple"], parents: ["Apple"], category: .produce, pantryGuidance: "2 Days", fridgeGuidance: "2 Weeks", pantryTips: "Keep Cool", fridgeTips: "Do not let fridge get too cold"))
}
