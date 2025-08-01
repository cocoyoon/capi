//
//  LoginView.swift
//  capi
//
//  Created by Claude on 7/29/25.
//

import SwiftUI

struct LoginView: View {
    @EnvironmentObject var authService: AuthenticationService
    @State private var email = ""
    @State private var password = ""
    @State private var isPasswordVisible = false
    @State private var showingAlert = false
    
    private var isFormValid: Bool {
        authService.validateLoginForm(email: email, password: password) == nil
    }
    
    var body: some View {
        VStack(spacing: Constants.Spacing.md) {
            // Email Field
            VStack(alignment: .leading, spacing: Constants.Spacing.xs) {
                Text("이메일")
                    .font(Constants.Typography.callout)
                    .foregroundColor(Constants.Colors.textSecondary)
                
                TextField("이메일을 입력하세요", text: $email)
                    .textFieldStyle(RoundedBorderTextFieldStyle())
                    .keyboardType(.emailAddress)
                    .autocapitalization(.none)
                    .disableAutocorrection(true)
            }
            
            // Password Field
            VStack(alignment: .leading, spacing: Constants.Spacing.xs) {
                Text("비밀번호")
                    .font(Constants.Typography.callout)
                    .foregroundColor(Constants.Colors.textSecondary)
                
                HStack {
                    Group {
                        if isPasswordVisible {
                            TextField("비밀번호를 입력하세요", text: $password)
                        } else {
                            SecureField("비밀번호를 입력하세요", text: $password)
                        }
                    }
                    .textFieldStyle(PlainTextFieldStyle())
                    
                    Button(action: {
                        isPasswordVisible.toggle()
                        Constants.Haptics.light()
                    }) {
                        Image(systemName: isPasswordVisible ? Constants.Images.eyeSlash : Constants.Images.eye)
                            .foregroundColor(Constants.Colors.textSecondary)
                    }
                }
                .padding(.horizontal, Constants.Spacing.sm)
                .padding(.vertical, Constants.Spacing.sm)
                .background(Constants.Colors.backgroundSecondary)
                .cornerRadius(Constants.CornerRadius.small)
                .overlay(
                    RoundedRectangle(cornerRadius: Constants.CornerRadius.small)
                        .stroke(Constants.Colors.textTertiary.opacity(0.3), lineWidth: 1)
                )
            }
            
            // Error Message
            if let errorMessage = authService.errorMessage {
                Text(errorMessage)
                    .font(Constants.Typography.footnote)
                    .foregroundColor(Constants.Colors.primaryRed)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal)
            }
            
            // Login Button
            Button(action: {
                Task {
                    await authService.login(email: email, password: password)
                    if authService.isAuthenticated {
                        Constants.Haptics.success()
                    } else {
                        Constants.Haptics.error()
                    }
                }
            }) {
                HStack {
                    if authService.isLoading {
                        ProgressView()
                            .progressViewStyle(CircularProgressViewStyle(tint: .white))
                            .scaleEffect(0.8)
                    } else {
                        Text("로그인")
                            .font(Constants.Typography.headline)
                    }
                }
            }
            .primaryButtonStyle()
            .disabled(!isFormValid || authService.isLoading)
            .opacity(isFormValid && !authService.isLoading ? 1.0 : 0.6)
            
            // Demo Login Button (for development)
            Button(action: {
                email = "demo@example.com"
                password = "password123"
                Task {
                    await authService.login(email: email, password: password)
                }
            }) {
                Text("데모 계정으로 로그인")
                    .font(Constants.Typography.callout)
            }
            .secondaryButtonStyle()
        }
        .padding(.horizontal, Constants.Spacing.md)
    }
}

#Preview {
    LoginView()
        .environmentObject(AuthenticationService())
        .padding()
}