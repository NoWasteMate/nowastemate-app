//
//  EditUserView.swift
//  nowastemate-app
//
//  Created by Frederik Dahl Hansen on 15/09/2026.
//

import SwiftUI

struct EditUserView: View {
    
    //state variables for user input
    @State private var email = ""
    @State private var firstName = ""
    @State private var lastName = ""
    @State private var notificationDays = 1
    @State private var notificationHour = 9
        
    var isFormValid: Bool {
        !email.isEmpty && !firstName.isEmpty && !lastName.isEmpty
    }
    
    
    //https://stackoverflow.com/questions/37900321/find-whether-two-swift-arrays-contain-the-same-elements
    //compare if anything has changed
    var notNewInput: Bool {
        email == authVM.userInfo?.email && firstName == authVM.userInfo?.firstName && lastName == authVM.userInfo?.lastName && notificationDays == authVM.userInfo?.notificationDays && notificationHour == authVM.userInfo?.notificationHour && Set(authVM.newDietaryRestrictions) == Set(authVM.userInfo?.dietaryRestrictions ?? [])
        
    }
    
    @State private var showAlert = false
    @State private var alertMessage = ""
    @State private var showError = false


    @EnvironmentObject var authVM: AuthViewModel
    
    @EnvironmentObject var productVM: ProductViewModel
    
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        ZStack {
            
            //https://medium.com/push-2-prod/gradients-in-swiftui-e3481685cb9d
            //making it span entire screen
            MeshBackground(palette: .family)
                .ignoresSafeArea()
            
            ScrollView {
                
                VStack(alignment: .leading, spacing: 24) {
                    
                    Image(systemName: "person.crop.circle.fill")
                        .resizable()
                        .scaledToFit()
                        .frame(width: 100, height: 100)
                        .frame(maxWidth: .infinity)
                        .symbolVariant(.circle)
                        .foregroundStyle(Color.baseText)
                    
                    VStack(spacing: 8) {
                        
                        Text("First Name")
                            .font(.headline)
                            .foregroundColor(Color.baseText)
                        
                        TextField("", text: $firstName)
                            .foregroundStyle(Color.baseText)
                            .padding(10)
                            .glassEffect(.regular, in: .rect(cornerRadius: 12))
                        
                        Text("Last Name")
                            .font(.headline)
                            .foregroundColor(Color.baseText)
                        
                        TextField("", text: $lastName)
                            .foregroundStyle(Color.baseText)
                            .padding(10)
                            .glassEffect(.regular, in: .rect(cornerRadius: 12))
                        
                        Text("Dietary Restrictions?")
                            .font(.headline)
                            .foregroundColor(Color.baseText)
                        
                        NavigationLink {
                            
                            DietaryRestrictionsView()
                                .navigationTitle("Dietary Restrictions")
                                .navigationBarTitleDisplayMode(.inline)
                            
                        } label: {
                            
                            HStack {
                                
                                Text(authVM.newDietaryRestrictions != [] ? "Edit Restrictions" : "Set Up Restrictions")
                                
                                Spacer()
                                
                                Image(systemName: "arrow.right")
                                    .resizable()
                                    .scaledToFit()
                                    .frame(width: 20, height: 20)
                                    .symbolVariant(.circle)
                                    .foregroundStyle(Color.baseText)
                            }
                        }
                        .foregroundStyle(Color.baseText)
                        .padding(10)
                        .glassEffect(.regular, in: .rect(cornerRadius: 12))
                        .tint(Color.baseText)
                        
                        Text("Email")
                            .font(.headline)
                            .foregroundColor(Color.baseText)
                            .bold()
                        
                        TextField("", text: $email)
                            .textInputAutocapitalization(.never)
                            .foregroundStyle(Color.baseText)
                            .padding(10)
                            .glassEffect(.regular, in: .rect(cornerRadius: 12))
                        //https://stackoverflow.com/questions/63332391/set-picker-starting-with-two-digit-numbers-from-00-swiftui
                        //https://wesleydegroot.nl/blog/swiftui-picker
                        //https://developer.apple.com/documentation/swiftui/view/tint(_:)-23xyq
                        
                        Section("Notification Setup") {
                            
                            VStack {
                                HStack {
                                    Text("Amount of days before expiry")

                                    Spacer()
                                    
                                    Picker("Day Selection", selection: $notificationDays) {
                                        ForEach(1..<4) { number in
                                            Text(String(number)).tag(number)
                                        }
                                    }
                                    .pickerStyle(.menu)
                                    .tint(Color.baseText)
                                }
                                
                                Divider()
                                    .padding(5)
                                
                                HStack {
                                    
                                    Text("Hour of the day to get notified")
                                    
                                    Spacer()
                                    
                                    Picker("Hour Selection", selection: $notificationHour) {
                                        ForEach(1..<24) { number in
                                            Text(String(number)).tag(number)
                                        }
                                    }
                                    .pickerStyle(.menu)
                                    .tint(Color.baseText)
                                }
                                
                            }.foregroundStyle(Color.baseText)
                                .frame(maxWidth: .infinity)
                                .padding(10)
                                .glassEffect(.regular, in: .rect(cornerRadius: 12))
                            
                        }.foregroundStyle(Color.baseText)
                        
                        
                        
                        
                        Button(!isFormValid || notNewInput ? "Please enter new details" : isFormValid ? "Save and Sign out" : "Please enter new details"){
                            
                            guard isFormValid else {
                                alertMessage = "Please enter your details."
                                showAlert = true
                                return
                            }
                            
                            if let user = authVM.user {
                                authVM.editRequest(email: email, firstName: firstName, lastName: lastName, dietaryRestrictions: authVM.newDietaryRestrictions, notificationDays: notificationDays, notificationHour: notificationHour)
                                
                                if (authVM.errorMessage != nil) {
                                    alertMessage = authVM.errorMessage ?? "Error"
                                    showError = true
                                } else {
                                    dismiss()
                                    
                            }
                            
                            }
                        }
                        .disabled(!isFormValid || notNewInput)
                        
                        //https://developer.apple.com/documentation/swiftui/alert
                        .alert(isPresented: $showAlert) {
                            Alert(
                                title: Text("Incorrect Input"),
                                message: Text(alertMessage)
                            )
                        }
                        
                        .alert("Error during edit", isPresented: $showAlert) {
                            Button("OK") {
                            }
                            
                        } message: {
                            Text(alertMessage)
                        }
                    
                        
                        .foregroundColor(Color.inverseBaseText)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                        .padding(.horizontal, 24)
                        .background(!isFormValid || notNewInput ? .gray : isFormValid ? .baseText : .gray)
                        .cornerRadius(30)
                        .padding(.top)
                        
                        Button("Logout"){
                            authVM.signOut()
                        }
                        .foregroundColor(Color.baseText)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                        .padding(.horizontal, 24)
                        .background(Color.familyGlow)
                        .cornerRadius(30)
                        .padding(.top)
                    }
                    .padding()
                }
                .padding(.horizontal, 30)
            }
            .toolbar {
                //https://holyswift.app/how-to-create-toolbar-in-swiftui/
                NavigationLink {
                    FAQView()
                        .navigationTitle("Our FAQ")
                        .navigationBarTitleDisplayMode(.inline)
                }
                label: {
                    //apple applies styling for us
                    Image(systemName: "info.circle")
                        .foregroundColor(Color.baseText)
                }
            }
            .onAppear {
                email = authVM.userInfo?.email ?? ""
                firstName = authVM.userInfo?.firstName ?? ""
                lastName = authVM.userInfo?.lastName ?? ""
                notificationDays = authVM.userInfo?.notificationDays ?? 1
                notificationHour = authVM.userInfo?.notificationHour ?? 9
            }
        }
    }
}


#if DEBUG
#Preview(traits: .appEnvironment) {
    EditUserView()
}
#endif
