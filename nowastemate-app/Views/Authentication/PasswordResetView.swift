//
//  PasswordResetView.swift
//  nowastemate-app
//
//  Created by Frederik Dahl Hansen on 01/12/2026.
//

import SwiftUI

struct PasswordResetView: View {
    
    //state variables for user input
    @Binding var email: String
    
    @EnvironmentObject var authVM: AuthViewModel
    
    //ref: https://medium.com/@kalidoss.shanmugam/swift-ios-email-validation-best-practices-and-solutions-05456e265d2f
    //using regex to check for valid emails
    func isValidEmailComplex(_ email: String) -> Bool {
        //the required format
        let emailRegex = "^[A-Z0-9._%+-]+@[A-Z0-9.-]+\\.[A-Z]{2,64}$"
        let emailPredicate = NSPredicate(format: "SELF MATCHES[c] %@", emailRegex)
        //checking if it fits format and returning true/false
        return emailPredicate.evaluate(with: email)
    }
    //this will update whenever the email changes, meaning it will live update as user is typing
    var isEmailValid: Bool {
        isValidEmailComplex(email)
    }
    
    @State private var showSuccess: Bool = false
    @State private var showError: Bool = false
    
    var body: some View {
        
        ZStack {
            
            //https://medium.com/push-2-prod/gradients-in-swiftui-e3481685cb9d
            //making it span entire screen
            MeshBackground(palette: .family)
                .ignoresSafeArea()
            VStack(alignment: .leading, spacing: 24) {

                //title
                Text("Password Reset")
                    //https://sarunw.com/posts/swiftui-text-font/
                    .font(
                            .largeTitle
                            .weight(.medium)
                        )
                    .fontDesign(.serif)
                    .foregroundColor(Color.baseText)
                    .frame(maxWidth: .infinity, alignment: .center)
                
                Image(systemName: "person.badge.key")
                    .resizable()
                    .scaledToFit()
                    .frame(width: 75, height: 75)
                    .frame(maxWidth: .infinity)
                    .symbolVariant(.circle)
                    .foregroundStyle(Color.baseText)

                VStack(spacing: 16) {
                    Text("Email")
                        .font(.headline)
                        .foregroundColor(Color.baseText)

                    TextField("", text: $email)
                        .textInputAutocapitalization(.never)
                        .padding(.vertical, 6)
                        .padding(.horizontal, 5)
                        .foregroundStyle(Color.baseText)

                        .overlay(
                            RoundedRectangle(cornerRadius: 6)
                                .stroke(Color.baseText, lineWidth: 1)
                        )
                    if (!isEmailValid && !email.isEmpty){
                        Text("Please ensure you enter a valid email")
                            .transition(.slide)
                            .font(.footnote)
                            .foregroundColor(Color.red)
                    }
                    //https://stackoverflow.com/questions/77755756/how-to-add-a-border-in-swiftui-with-clipshape
                    //adding the rounded border
                    

                    Button(!email.isEmpty ? "Request password reset" : "Enter Email"){
                        
                        authVM.sendPasswordResetRequest(email: email)
                        
                        email = ""
                    }
                        //https://www.avanderlee.com/swiftui/swiftui-alert-presenting/
                    
                    .foregroundColor(!email.isEmpty ? Color.baseText : Color.baseText.opacity(0.5) )
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
                    .padding(.horizontal, 24)
                    //https://stackoverflow.com/questions/71446122/custom-coloring-with-if-else-in-swiftui Conditional coloring
                    .background(!email.isEmpty ?  Color.familyGlow : .white.opacity(0.15))
                    //https://sarunw.com/posts/swiftui-button-disable/
                    .cornerRadius(30)
                        
                    .alert("Error", isPresented: $showError, actions: {
                        
                    }, message: {
                        Text(authVM.resetStatus)
                    })
                    //because of email protection in firebase auth, a success will trigger, even if we don't have the email on file.
                    //https://medium.com/coffee-software/firebase-email-enumeration-enforcement-a-workaround-for-fetchsigninmethodsforemail-13a72a88f26e
                    .alert("Success", isPresented: $showSuccess, actions: {
                        
                    }, message: {
                        Text("If an email exists for this address, they will receive a reset link shortly.")
                    })
                    
                }
                .onChange(of: authVM.resetStatus){
                    if (authVM.resetStatus) != "" {
                        if (authVM.resetStatus == "Success"){
                            showSuccess = true
                        } else {
                            showError = true
                        }
                    }
                }
                
                //https://stackoverflow.com/questions/65202061/swiftui-apply-background-color-to-rounded-rectangle
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(16)
                .glassEffect(.regular, in: .rect(cornerRadius: 24))
                .padding(.horizontal, 24)
            }
            .padding(.horizontal, 30)
        }
        .edgesIgnoringSafeArea(.all)
    }
}
