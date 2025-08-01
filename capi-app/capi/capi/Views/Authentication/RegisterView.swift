//
//  RegisterView.swift
//  capi
//
//  Created by Claude on 7/29/25.
//

import SwiftUI

struct RegisterView: View {
    @EnvironmentObject var authService: AuthenticationService
    @State private var email = ""
    @State private var password = ""
    @State private var confirmPassword = ""
    @State private var isPasswordVisible = false
    @State private var isConfirmPasswordVisible = false
    
    private var isFormValid: Bool {
        authService.validateLoginForm(email: email, password: password) == nil &&
        password == confirmPassword && !confirmPassword.isEmpty
    }
    
    private var passwordMatchError: String? {
        if !confirmPassword.isEmpty && password != confirmPassword {
            return "비밀번호가 일치하지 않습니다."
        }
        return nil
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
                
                // Password requirements
                if !password.isEmpty {
                    Text("최소 6자 이상")
                        .font(Constants.Typography.caption)
                        .foregroundColor(password.count >= 6 ? Constants.Colors.primaryGreen : Constants.Colors.textSecondary)
                }
            }
            
            // Confirm Password Field
            VStack(alignment: .leading, spacing: Constants.Spacing.xs) {
                Text("비밀번호 확인")
                    .font(Constants.Typography.callout)
                    .foregroundColor(Constants.Colors.textSecondary)
                
                HStack {
                    Group {
                        if isConfirmPasswordVisible {
                            TextField("비밀번호를 다시 입력하세요", text: $confirmPassword)
                        } else {
                            SecureField("비밀번호를 다시 입력하세요", text: $confirmPassword)
                        }
                    }
                    .textFieldStyle(PlainTextFieldStyle())
                    
                    Button(action: {
                        isConfirmPasswordVisible.toggle()
                        Constants.Haptics.light()
                    }) {
                        Image(systemName: isConfirmPasswordVisible ? Constants.Images.eyeSlash : Constants.Images.eye)
                            .foregroundColor(Constants.Colors.textSecondary)
                    }
                }
                .padding(.horizontal, Constants.Spacing.sm)
                .padding(.vertical, Constants.Spacing.sm)
                .background(Constants.Colors.backgroundSecondary)
                .cornerRadius(Constants.CornerRadius.small)
                .overlay(
                    RoundedRectangle(cornerRadius: Constants.CornerRadius.small)
                        .stroke(passwordMatchError != nil ? Constants.Colors.primaryRed : Constants.Colors.textTertiary.opacity(0.3), lineWidth: 1)
                )
            }
            
            // Error Messages
            VStack(spacing: Constants.Spacing.xs) {
                if let errorMessage = authService.errorMessage {
                    Text(errorMessage)
                        .font(Constants.Typography.footnote)
                        .foregroundColor(Constants.Colors.primaryRed)
                        .multilineTextAlignment(.center)
                }
                
                if let passwordError = passwordMatchError {
                    Text(passwordError)
                        .font(Constants.Typography.footnote)
                        .foregroundColor(Constants.Colors.primaryRed)
                        .multilineTextAlignment(.center)
                }
            }
            .padding(.horizontal)
            
            // Register Button
            Button(action: {
                Task {
                    await authService.register(email: email, password: password)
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
                        Text("계정 만들기")
                            .font(Constants.Typography.headline)
                    }
                }
            }
            .primaryButtonStyle()
            .disabled(!isFormValid || authService.isLoading)
            .opacity(isFormValid && !authService.isLoading ? 1.0 : 0.6)
            
            // Terms and Privacy (placeholder)
            Text("계정을 만들면 이용약관과 개인정보 처리방침에 동의하는 것으로 간주됩니다.")
                .font(Constants.Typography.caption)
                .foregroundColor(Constants.Colors.textTertiary)
                .multilineTextAlignment(.center)
                .padding(.horizontal)
        }
        .padding(.horizontal, Constants.Spacing.md)
    }
}

#Preview {
    RegisterView()
        .environmentObject(AuthenticationService())
        .padding()
}