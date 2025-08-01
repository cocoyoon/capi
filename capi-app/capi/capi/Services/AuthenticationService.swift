//
//  AuthenticationService.swift
//  capi
//
//  Created by Claude on 7/29/25.
//

import Foundation
import SwiftUI

@MainActor
class AuthenticationService: ObservableObject {
    @Published var currentUser: UserProfile?
    @Published var isAuthenticated = false
    @Published var isLoading = false
    @Published var errorMessage: String?
    
    private let keychainService = KeychainService()
    private let apiService = APIService.shared
    
    init() {
        checkAuthenticationStatus()
    }
    
    // MARK: - Authentication Methods
    func login(email: String, password: String) async {
        isLoading = true
        errorMessage = nil
        
        do {
            let request = LoginRequest(email: email, password: password)
            let response: AuthResponse = try await apiService.post("/auth/login", body: request, responseType: AuthResponse.self)
            
            // Save JWT to Keychain
            try keychainService.save(token: response.accessToken)
            
            // Update authentication state
            currentUser = response.user
            isAuthenticated = true
            
        } catch {
            errorMessage = error.localizedDescription
        }
        
        isLoading = false
    }
    
    func register(email: String, password: String) async {
        isLoading = true
        errorMessage = nil
        
        do {
            let request = RegisterRequest(email: email, password: password)
            let response: AuthResponse = try await apiService.post("/auth/register", body: request, responseType: AuthResponse.self)
            
            // Save JWT to Keychain
            try keychainService.save(token: response.accessToken)
            
            // Update authentication state
            currentUser = response.user
            isAuthenticated = true
            
        } catch {
            errorMessage = error.localizedDescription
        }
        
        isLoading = false
    }
    
    func logout() {
        keychainService.deleteToken()
        currentUser = nil
        isAuthenticated = false
        errorMessage = nil
    }
    
    // MARK: - Helper Methods
    private func checkAuthenticationStatus() {
        // Check if we have a valid token
        guard keychainService.isTokenValid() else {
            logout()
            return
        }
        
        // Validate token with server
        Task {
            do {
                let user: UserProfile = try await apiService.get("/auth/me", type: UserProfile.self)
                currentUser = user
                isAuthenticated = true
            } catch {
                // Token is invalid or expired
                logout()
            }
        }
    }
    
    func refreshUserProfile() async {
        guard isAuthenticated else { return }
        
        do {
            let user: UserProfile = try await apiService.get("/auth/me", type: UserProfile.self)
            currentUser = user
        } catch {
            // If refresh fails, logout user
            logout()
        }
    }
    
    // MARK: - Validation Methods
    func isValidEmail(_ email: String) -> Bool {
        let emailRegex = "[A-Z0-9a-z._%+-]+@[A-Za-z0-9.-]+\\.[A-Za-z]{2,64}"
        let emailPredicate = NSPredicate(format:"SELF MATCHES %@", emailRegex)
        return emailPredicate.evaluate(with: email)
    }
    
    func isValidPassword(_ password: String) -> Bool {
        return password.count >= 6
    }
    
    func validateLoginForm(email: String, password: String) -> String? {
        if email.isEmpty {
            return "이메일을 입력해주세요."
        }
        
        if !isValidEmail(email) {
            return "올바른 이메일 형식을 입력해주세요."
        }
        
        if password.isEmpty {
            return "비밀번호를 입력해주세요."
        }
        
        if !isValidPassword(password) {
            return "비밀번호는 최소 6자 이상이어야 합니다."
        }
        
        return nil
    }
}