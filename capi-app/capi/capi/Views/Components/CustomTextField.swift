//
//  CustomTextField.swift
//  capi
//
//  Created by Claude on 7/29/25.
//

import SwiftUI

struct CustomTextField: View {
    let title: String
    let placeholder: String
    @Binding var text: String
    var keyboardType: UIKeyboardType = .default
    
    var body: some View {
        VStack(alignment: .leading, spacing: Constants.Spacing.sm) {
            Text(title)
                .font(Constants.Typography.callout)
                .foregroundColor(Constants.Colors.textSecondary)
            
            TextField(placeholder, text: $text)
                .font(Constants.Typography.body)
                .foregroundColor(Constants.Colors.textPrimary)
                .padding(.horizontal, Constants.Spacing.md)
                .padding(.vertical, Constants.Spacing.md)
                .background(
                    RoundedRectangle(cornerRadius: Constants.CornerRadius.medium)
                        .fill(Constants.Colors.glassBackground)
                        .overlay(
                            RoundedRectangle(cornerRadius: Constants.CornerRadius.medium)
                                .stroke(Constants.Colors.glassBorder, lineWidth: 1)
                        )
                )
                .keyboardType(keyboardType)
        }
    }
}

#Preview {
    VStack(spacing: 20) {
        CustomTextField(
            title: "Asset Name",
            placeholder: "Enter asset name",
            text: .constant("")
        )
        
        CustomTextField(
            title: "Quantity",
            placeholder: "0",
            text: .constant("100"),
            keyboardType: .decimalPad
        )
    }
    .padding()
    .background(
        LinearGradient(
            gradient: Gradient(stops: [
                .init(color: Constants.Colors.gradientTop, location: 0),
                .init(color: Constants.Colors.gradientMiddle, location: 0.5),
                .init(color: Constants.Colors.gradientBottom, location: 1)
            ]),
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    )
}