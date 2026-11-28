//
//  MarkProductQuantitySheet.swift
//  nowastemate-app
//
//  Created by Julius Nillo on 2026-11-28.
//

import SwiftUI

// "How many?" step when marking a product consumed or wasted
// only shown when quantity > 1, so 1 .. quantity is always a valid range

struct MarkProductQuantitySheet: View {
    let product: Product
    let outcome: ProductOutcome
    @Binding var amount: Int
    let onConfirm: () -> Void
    
    @Environment(\.dismiss) private var dismiss
    
    var body: some View {
        NavigationStack {
            Form {
                Section(product.name) {
                    // Stepper disables - at 1 and + at the full quantity by itself
                    Stepper("\(amount) of \(product.quantity)", value: $amount, in: 1...product.quantity)
                }
            }
            .navigationTitle("Mark as \(outcome.rawValue)?")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) { Button("Confirm", action: onConfirm) }
            }
        }
        // reference: https://developer.apple.com/documentation/swiftui/presentationdetent/medium
        .presentationDetents([.height(200), .medium])
    }
}

#if DEBUG
#Preview {
    MarkProductQuantitySheet(product: Product(name: "Eggs", quantity: 12, createdAt: ""), outcome: .consumed, amount: .constant(12)) { }
}
#endif
