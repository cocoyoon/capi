//
//  KeychainService.swift
//  capi
//
//  Created by Claude on 7/29/25.
//

import Foundation
import Security

class KeychainService {
    private let service = "capi.app"
    private let tokenKey = "jwt_token"
    
    // MARK: - JWT Token Management
    func save(token: String) throws {
        let data = token.data(using: .utf8)!
        
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: tokenKey,
            kSecValueData as String: data
        ]
        
        // Delete existing token first
        SecItemDelete(query as CFDictionary)
        
        // Add new token
        let status = SecItemAdd(query as CFDictionary, nil)
        guard status == errSecSuccess else {
            throw KeychainError.unableToSave
        }
    }
    
    func getToken() -> String? {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: tokenKey,
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne
        ]
        
        var result: AnyObject?
        let status = SecItemCopyMatching(query as CFDictionary, &result)
        
        guard status == errSecSuccess,
              let data = result as? Data,
              let token = String(data: data, encoding: .utf8) else {
            return nil
        }
        
        return token
    }
    
    func deleteToken() {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: tokenKey
        ]
        
        SecItemDelete(query as CFDictionary)
    }
    
    // MARK: - Token Validation
    func isTokenValid() -> Bool {
        guard let token = getToken() else { return false }
        
        // Basic JWT validation - check expiration
        let components = token.components(separatedBy: ".")
        guard components.count == 3 else { return false }
        
        // Decode payload (simplified validation)
        let payload = components[1]
        guard let data = base64UrlDecode(payload),
              let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let exp = json["exp"] as? TimeInterval else {
            return false
        }
        
        // Check if token is expired
        let expirationDate = Date(timeIntervalSince1970: exp)
        return expirationDate > Date()
    }
    
    private func base64UrlDecode(_ value: String) -> Data? {
        var base64 = value
            .replacingOccurrences(of: "-", with: "+")
            .replacingOccurrences(of: "_", with: "/")
        
        let length = Double(base64.lengthOfBytes(using: .utf8))
        let requiredLength = 4 * ceil(length / 4.0)
        let paddingLength = requiredLength - length
        if paddingLength > 0 {
            let padding = "".padding(toLength: Int(paddingLength), withPad: "=", startingAt: 0)
            base64 += padding
        }
        return Data(base64Encoded: base64)
    }
}

enum KeychainError: Error, LocalizedError {
    case unableToSave
    case unableToRetrieve
    case tokenExpired
    case invalidToken
    
    var errorDescription: String? {
        switch self {
        case .unableToSave:
            return "토큰을 저장할 수 없습니다."
        case .unableToRetrieve:
            return "토큰을 불러올 수 없습니다."
        case .tokenExpired:
            return "토큰이 만료되었습니다."
        case .invalidToken:
            return "유효하지 않은 토큰입니다."
        }
    }
}