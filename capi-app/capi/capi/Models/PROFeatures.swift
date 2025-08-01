//
//  PROFeatures.swift
//  capi
//
//  Created by Claude on 7/29/25.
//

import Foundation
import SwiftUI

// MARK: - DCA Simulation Models
struct DCASimulation: Codable, Identifiable {
    let id: UUID
    let userId: UUID
    let ticker: String
    let investmentAmount: Decimal
    let investmentPeriod: Int
    let startDate: Date
    let simulationResult: DCASimulationResult?
    let createdAt: Date
    
    enum CodingKeys: String, CodingKey {
        case id, ticker
        case userId = "user_id"
        case investmentAmount = "investment_amount"
        case investmentPeriod = "investment_period"
        case startDate = "start_date"
        case simulationResult = "simulation_result"
        case createdAt = "created_at"
    }
}

struct DCASimulationResult: Codable {
    let totalInvested: Decimal
    let finalValue: Decimal
    let totalReturn: Decimal
    let returnPercentage: Decimal
    let chartData: [DCADataPoint]
    
    enum CodingKeys: String, CodingKey {
        case chartData = "chart_data"
        case totalInvested = "total_invested"
        case finalValue = "final_value"
        case totalReturn = "total_return"
        case returnPercentage = "return_percentage"
    }
    
    var isPositiveReturn: Bool {
        totalReturn >= 0
    }
    
    var returnColor: Color {
        isPositiveReturn ? .green : .red
    }
    
    var formattedTotalInvested: String {
        "$\(totalInvested.formatted(.number.precision(.fractionLength(2))))"
    }
    
    var formattedFinalValue: String {
        "$\(finalValue.formatted(.number.precision(.fractionLength(2))))"
    }
    
    var formattedTotalReturn: String {
        let sign = isPositiveReturn ? "+" : ""
        return "\(sign)$\(totalReturn.formatted(.number.precision(.fractionLength(2))))"
    }
    
    var formattedReturnPercentage: String {
        let sign = isPositiveReturn ? "+" : ""
        return "\(sign)\(returnPercentage.formatted(.number.precision(.fractionLength(2))))%"
    }
}

struct DCADataPoint: Codable, Identifiable {
    let id = UUID()
    let date: Date
    let investedAmount: Decimal
    let portfolioValue: Decimal
    let price: Decimal
    
    enum CodingKeys: String, CodingKey {
        case date
        case investedAmount = "invested_amount"
        case portfolioValue = "portfolio_value"
        case price
    }
}

struct DCASimulationRequest: Codable {
    let ticker: String
    let investmentAmount: Decimal
    let investmentPeriod: Int
    let startDate: Date
    
    enum CodingKeys: String, CodingKey {
        case ticker
        case investmentAmount = "investment_amount"
        case investmentPeriod = "investment_period"
        case startDate = "start_date"
    }
}

// MARK: - Asset Recommendation Models
struct AssetRecommendation: Codable, Identifiable {
    let id: UUID
    let userId: UUID
    let recommendedTicker: String
    let recommendationType: RecommendationType
    let confidenceScore: Decimal?
    let reasoning: String?
    let createdAt: Date
    
    enum CodingKeys: String, CodingKey {
        case id, reasoning
        case userId = "user_id"
        case recommendedTicker = "recommended_ticker"
        case recommendationType = "recommendation_type"
        case confidenceScore = "confidence_score"
        case createdAt = "created_at"
    }
}

struct AssetRecommendationDto: Codable {
    let ticker: String
    let name: String
    let recommendationType: RecommendationType
    let confidenceScore: Decimal
    let reasoning: String
    let currentPrice: Decimal
    
    enum CodingKeys: String, CodingKey {
        case ticker, name, reasoning
        case recommendationType = "recommendation_type"
        case confidenceScore = "confidence_score"
        case currentPrice = "current_price"
    }
    
    var formattedPrice: String {
        "$\(currentPrice.formatted(.number.precision(.fractionLength(2))))"
    }
    
    var confidencePercentage: String {
        "\((confidenceScore * 100).formatted(.number.precision(.fractionLength(0))))%"
    }
}

enum RecommendationType: String, Codable, CaseIterable {
    case hedge = "hedge"
    case diversify = "diversify"
    case growth = "growth"
    
    var displayName: String {
        switch self {
        case .hedge: return "헤징"
        case .diversify: return "분산투자"
        case .growth: return "성장"
        }
    }
    
    var description: String {
        switch self {
        case .hedge: return "리스크를 줄이는 자산"
        case .diversify: return "포트폴리오 다각화"
        case .growth: return "성장 잠재력이 높은 자산"
        }
    }
    
    var icon: String {
        switch self {
        case .hedge: return "shield.fill"
        case .diversify: return "chart.pie.fill"
        case .growth: return "arrow.up.right"
        }
    }
    
    var color: Color {
        switch self {
        case .hedge: return .blue
        case .diversify: return .purple
        case .growth: return .green
        }
    }
}

struct RecommendationResponse: Codable {
    let recommendations: [AssetRecommendationDto]
}