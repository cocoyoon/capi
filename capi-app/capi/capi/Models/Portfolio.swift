//
//  Portfolio.swift
//  capi
//
//  Created by Claude on 7/29/25.
//

import Foundation
import SwiftUI
import Charts

struct Portfolio: Codable, Identifiable {
    let id: UUID
    let totalValue: Decimal
    let totalInvested: Decimal
    let dailyChange: Decimal
    let dailyChangePercent: Decimal
    let assets: [AssetWithPrice]
    
    enum CodingKeys: String, CodingKey {
        case id
        case assets
        case totalValue = "total_value"
        case totalInvested = "total_invested"
        case dailyChange = "daily_change"
        case dailyChangePercent = "daily_change_percent"
    }
    
    var isDailyGain: Bool {
        dailyChange >= 0
    }
    
    var dailyChangeColor: Color {
        isDailyGain ? Color.green : Color.red
    }
    
    var formattedTotalValue: String {
        "$\(totalValue.formatted(.number.precision(.fractionLength(2))))"
    }
    
    var formattedDailyChange: String {
        let sign = isDailyGain ? "+" : ""
        return "\(sign)$\(dailyChange.formatted(.number.precision(.fractionLength(2))))"
    }
    
    var formattedDailyChangePercent: String {
        let sign = isDailyGain ? "+" : ""
        return "\(sign)\(dailyChangePercent.formatted(.number.precision(.fractionLength(2))))%"
    }
    
    // Sample data for development
    static let sample = Portfolio(
        id: UUID(),
        totalValue: 12345.67,
        totalInvested: 10000.00,
        dailyChange: 234.56,
        dailyChangePercent: 1.94,
        assets: [
            AssetWithPrice(
                id: UUID(),
                name: "Apple Inc.",
                ticker: "AAPL",
                quantity: 10.0,
                averagePrice: 150.00,
                currentPrice: 175.50,
                totalValue: 1755.00,
                profitLoss: 255.00,
                profitLossPercent: 17.0
            ),
            AssetWithPrice(
                id: UUID(),
                name: "Bitcoin",
                ticker: "BTC",
                quantity: 0.5,
                averagePrice: 40000.00,
                currentPrice: 43250.00,
                totalValue: 21625.00,
                profitLoss: 1625.00,
                profitLossPercent: 8.125
            ),
            AssetWithPrice(
                id: UUID(),
                name: "Tesla Inc.",
                ticker: "TSLA",
                quantity: 5.0,
                averagePrice: 220.00,
                currentPrice: 195.30,
                totalValue: 976.50,
                profitLoss: -123.50,
                profitLossPercent: -11.23
            )
        ]
    )
}

// MARK: - Chart Data Models
struct PortfolioChartData: Identifiable, Equatable {
    let id = UUID()
    let date: Date
    let value: Double
    
    static func == (lhs: PortfolioChartData, rhs: PortfolioChartData) -> Bool {
        return lhs.id == rhs.id
    }
    
    static let sampleData: [PortfolioChartData] = {
        let calendar = Calendar.current
        let now = Date()
        var data: [PortfolioChartData] = []
        
        // Generate 30 days of sample data
        for i in stride(from: 29, through: 0, by: -1) {
            let date = calendar.date(byAdding: .day, value: -i, to: now) ?? now
            let baseValue = 10000.0
            let randomVariation = Double.random(in: -500...2000)
            let trendValue = Double(i) * 15 // Slight upward trend
            let value = baseValue + randomVariation + trendValue
            
            data.append(PortfolioChartData(date: date, value: value))
        }
        
        return data
    }()
    
    // Generate today's realistic portfolio fluctuation data (00:00 - 23:00)
    static let todaySampleData: [PortfolioChartData] = {
        let calendar = Calendar.current
        let now = Date()
        let startOfDay = calendar.startOfDay(for: now)
        var data: [PortfolioChartData] = []
        
        let currentValue = 157323.94 // Current portfolio value from screenshot
        let startingValue = 131500.0 // Starting value (from screenshot bottom)
        let currentHour = calendar.component(.hour, from: now)
        
        // Create realistic intraday pattern
        let portfolioPattern: [Double] = [
            131500.00, // 00:00 - Night low
            131200.00, // 01:00 - Slight dip
            131800.00, // 02:00 - Small recovery
            131600.00, // 03:00 - Consolidation
            131400.00, // 04:00 - Pre-market dip
            132100.00, // 05:00 - Early movement
            133200.00, // 06:00 - Pre-market activity
            135400.00, // 07:00 - Pre-market rally
            138900.00, // 08:00 - Market preparation
            142300.00, // 09:00 - Market open surge
            145600.00, // 10:00 - Morning rally
            148200.00, // 11:00 - Continued growth
            151800.00, // 12:00 - Midday peak
            149600.00, // 13:00 - Lunch dip
            152400.00, // 14:00 - Afternoon recovery
            155100.00, // 15:00 - Strong afternoon
            157800.00, // 16:00 - Market close rally
            157200.00, // 17:00 - After hours slight dip
            156900.00, // 18:00 - Evening consolidation
            157100.00, // 19:00 - Stable
            157000.00, // 20:00 - Minor fluctuation
            157200.00, // 21:00 - Evening uptick
            157323.94, // 22:00 - Current value
            157323.94  // 23:00 - Projected stable
        ]
        
        // Generate data points for each hour
        for hour in 0...23 {
            let date = calendar.date(byAdding: .hour, value: hour, to: startOfDay) ?? startOfDay
            let value = portfolioPattern[hour]
            
            data.append(PortfolioChartData(date: date, value: value))
        }
        
        return data
    }()
}

// MARK: - Chart Time Periods
enum ChartMode: String, CaseIterable {
    case daily = "일일"
    case longTerm = "장기"
    
    var displayName: String {
        return self.rawValue
    }
}

enum ChartTimePeriod: String, CaseIterable {
    case day = "1D"
    case week = "1W" 
    case month = "1M"
    case threeMonth = "3M"
    case year = "1Y"
    case all = "All"
    
    var displayName: String {
        return self.rawValue
    }
    
    var updateInterval: TimeInterval {
        switch self {
        case .day:
            return 60 // 1분 (무료)
        case .week:
            return 300 // 5분 (무료)
        case .month:
            return 600 // 10분 (무료)
        case .threeMonth:
            return 900 // 15분 (무료)
        case .year:
            return 1800 // 30분 (무료)
        case .all:
            return 3600 // 1시간 (무료)
        }
    }
    
    var proUpdateInterval: TimeInterval {
        switch self {
        case .day:
            return 5 // 5초 실시간 (PRO)
        case .week:
            return 30 // 30초 (PRO)
        case .month:
            return 60 // 1분 (PRO)
        case .threeMonth:
            return 180 // 3분 (PRO)
        case .year:
            return 300 // 5분 (PRO)
        case .all:
            return 600 // 10분 (PRO)
        }
    }
    
    var requiresPro: Bool {
        return self == .day // 1D 실시간은 PRO 전용
    }
}