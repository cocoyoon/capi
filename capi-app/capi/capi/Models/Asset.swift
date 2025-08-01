//
//  Asset.swift
//  capi
//
//  Created by Claude on 7/29/25.
//

import Foundation
import SwiftUI

struct PortfolioAsset: Codable, Identifiable {
    let id: UUID
    let userId: UUID
    let assetId: UUID
    let quantity: Decimal
    let averagePrice: Decimal
    let totalInvested: Decimal
    let createdAt: Date
    let updatedAt: Date
    
    enum CodingKeys: String, CodingKey {
        case id, quantity
        case userId = "user_id"
        case assetId = "asset_id"
        case averagePrice = "average_price"
        case totalInvested = "total_invested"
        case createdAt = "created_at"
        case updatedAt = "updated_at"
    }
}

struct AssetWithPrice: Codable, Identifiable {
    let id: UUID
    let name: String
    let ticker: String
    let quantity: Decimal
    let averagePrice: Decimal
    let currentPrice: Decimal
    let totalValue: Decimal
    let profitLoss: Decimal
    let profitLossPercent: Decimal
    
    enum CodingKeys: String, CodingKey {
        case id, name, ticker, quantity
        case averagePrice = "average_price"
        case currentPrice = "current_price"
        case totalValue = "total_value"
        case profitLoss = "profit_loss"
        case profitLossPercent = "profit_loss_percent"
    }
    
    var isProfit: Bool {
        profitLoss >= 0
    }
    
    var changeColor: Color {
        isProfit ? Color.green : Color.red
    }
    
    var formattedProfitLoss: String {
        let sign = isProfit ? "+" : ""
        return "\(sign)$\(profitLoss.formatted(.number.precision(.fractionLength(2))))"
    }
    
    var formattedProfitLossPercent: String {
        let sign = isProfit ? "+" : ""
        return "\(sign)\(profitLossPercent.formatted(.number.precision(.fractionLength(2))))%"
    }
}

struct AssetType: Codable, Identifiable, Hashable {
    let id: Int
    let name: String
    let category: String
    
    static let defaultTypes: [AssetType] = [
        AssetType(id: 1, name: "주식", category: "stock"),
        AssetType(id: 2, name: "암호화폐", category: "crypto"),
        AssetType(id: 3, name: "직접입력", category: "custom")
    ]
}

// MARK: - Request Models
struct CreateAssetRequest: Codable {
    let name: String
    let ticker: String
    let quantity: Decimal
    let averagePrice: Decimal
    
    enum CodingKeys: String, CodingKey {
        case name, ticker, quantity
        case averagePrice = "average_price"
    }
}

struct UpdateAssetRequest: Codable {
    let name: String?
    let ticker: String?
    let quantity: Decimal?
    let averagePrice: Decimal?
    
    enum CodingKeys: String, CodingKey {
        case name, ticker, quantity
        case averagePrice = "average_price"
    }
}
