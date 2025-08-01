//
//  User.swift
//  capi
//
//  Created by Claude on 7/29/25.
//

import Foundation
import SwiftUI

struct User: Codable, Identifiable {
    let id: UUID
    let email: String
    let subscriptionTier: SubscriptionTier
    let createdAt: Date
    let updatedAt: Date
    
    enum CodingKeys: String, CodingKey {
        case id, email
        case subscriptionTier = "subscription_tier"
        case createdAt = "created_at"
        case updatedAt = "updated_at"
    }
}

enum SubscriptionTier: String, Codable, CaseIterable {
    case free = "free"
    case pro = "pro"
    
    var displayName: String {
        switch self {
        case .free: return "무료"
        case .pro: return "PRO"
        }
    }
    
    var isPro: Bool {
        self == .pro
    }
}

struct UserProfile: Codable {
    let id: UUID
    let email: String
    let subscriptionTier: SubscriptionTier
    
    enum CodingKeys: String, CodingKey {
        case id, email
        case subscriptionTier = "subscription_tier"
    }
}

// MARK: - Authentication Models
struct AuthResponse: Codable {
    let accessToken: String
    let tokenType: String
    let expiresIn: Int64
    let user: UserProfile
    
    enum CodingKeys: String, CodingKey {
        case user
        case accessToken = "access_token"
        case tokenType = "token_type"
        case expiresIn = "expires_in"
    }
}

struct LoginRequest: Codable {
    let email: String
    let password: String
}

struct RegisterRequest: Codable {
    let email: String
    let password: String
}