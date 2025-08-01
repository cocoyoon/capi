//
//  MarketData.swift
//  capi
//
//  Created by Claude on 7/29/25.
//

import Foundation

struct MarketData: Codable {
    let ticker: String
    let currentPrice: Decimal
    let change24h: Decimal?
    let volume24h: Decimal?
    let marketCap: Decimal?
    let lastUpdated: Date
    
    enum CodingKeys: String, CodingKey {
        case ticker
        case currentPrice = "current_price"
        case change24h = "change_24h"
        case volume24h = "volume_24h"
        case marketCap = "market_cap"
        case lastUpdated = "last_updated"
    }
}

struct MarketPriceResponse: Codable {
    let prices: [String: MarketData]
}

struct NewsArticle: Codable {
    let title: String
    let summary: String
    let url: String
    let publishedAt: Date
    let source: String
    
    enum CodingKeys: String, CodingKey {
        case title, summary, url, source
        case publishedAt = "published_at"
    }
}

struct NewsResponse: Codable {
    let articles: [NewsArticle]
}