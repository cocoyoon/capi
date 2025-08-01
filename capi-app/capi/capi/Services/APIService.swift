//
//  APIService.swift
//  capi
//
//  Created by Claude on 7/29/25.
//

import Foundation

class APIService: ObservableObject {
    static let shared = APIService()
    
    private let baseURL = "http://127.0.0.1:8080/api"
    private let keychainService = KeychainService()
    private let session: URLSession
    
    // Configure URLSession for local development
    private static func createURLSession() -> URLSession {
        let config = URLSessionConfiguration.default
        config.timeoutIntervalForRequest = 30.0
        config.timeoutIntervalForResource = 60.0
        return URLSession(configuration: config)
    }
    
    // Mock mode for development - set to false when backend is ready
    private let isMockMode = false
    
    private init() {
        self.session = Self.createURLSession()
    }
    
    // MARK: - Generic Request Methods
    func get<T: Codable>(_ endpoint: String, type: T.Type = T.self) async throws -> T {
        if isMockMode {
            return try await handleMockRequest(endpoint: endpoint, method: "GET", type: type)
        }
        
        let request = try createRequest(endpoint: endpoint, method: "GET")
        return try await performRequest(request, type: type)
    }
    
    func post<T: Codable, U: Codable>(_ endpoint: String, body: T, responseType: U.Type = U.self) async throws -> U {
        if isMockMode {
            return try await handleMockRequest(endpoint: endpoint, method: "POST", body: body, type: responseType)
        }
        
        var request = try createRequest(endpoint: endpoint, method: "POST")
        request.httpBody = try JSONEncoder().encode(body)
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        
        return try await performRequest(request, type: responseType)
    }
    
    func put<T: Codable, U: Codable>(_ endpoint: String, body: T, responseType: U.Type = U.self) async throws -> U {
        if isMockMode {
            return try await handleMockRequest(endpoint: endpoint, method: "PUT", body: body, type: responseType)
        }
        
        var request = try createRequest(endpoint: endpoint, method: "PUT")
        request.httpBody = try JSONEncoder().encode(body)
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        
        return try await performRequest(request, type: responseType)
    }
    
    func delete(_ endpoint: String) async throws {
        if isMockMode {
            // Mock delete - just return success
            try await Task.sleep(nanoseconds: 500_000_000) // 0.5 second delay
            return
        }
        
        let request = try createRequest(endpoint: endpoint, method: "DELETE")
        let (_, response) = try await session.data(for: request)
        
        guard let httpResponse = response as? HTTPURLResponse else {
            throw APIError.invalidResponse
        }
        
        guard 200...299 ~= httpResponse.statusCode else {
            throw APIError.serverError(httpResponse.statusCode)
        }
    }
    
    // MARK: - Request Creation
    private func createRequest(endpoint: String, method: String) throws -> URLRequest {
        // Use different base URL for auth endpoints
        let fullURL: String
        if endpoint.hasPrefix("/auth") {
            fullURL = "http://127.0.0.1:8080" + endpoint
        } else {
            fullURL = baseURL + endpoint
        }
        
        print("🌐 API Request: \(method) \(fullURL)")
        
        guard let url = URL(string: fullURL) else {
            print("❌ Invalid URL: \(fullURL)")
            throw APIError.invalidURL
        }
        
        var request = URLRequest(url: url)
        request.httpMethod = method
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        
        // Add JWT token if available (except for auth endpoints)
        if !endpoint.hasPrefix("/auth") {
            if let token = keychainService.getToken() {
                request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
            }
        }
        
        return request
    }
    
    // MARK: - Request Execution
    private func performRequest<T: Codable>(_ request: URLRequest, type: T.Type) async throws -> T {
        do {
            print("🔄 Making request to: \(request.url?.absoluteString ?? "unknown")")
            let (data, response) = try await session.data(for: request)
            
            guard let httpResponse = response as? HTTPURLResponse else {
                print("❌ Invalid HTTP response")
                throw APIError.invalidResponse
            }
            
            print("📊 Response status: \(httpResponse.statusCode)")
            
            guard 200...299 ~= httpResponse.statusCode else {
                print("❌ HTTP Error: \(httpResponse.statusCode)")
                if let responseString = String(data: data, encoding: .utf8) {
                    print("Response body: \(responseString)")
                }
                
                if httpResponse.statusCode == 401 {
                    // Token expired - clear it
                    keychainService.deleteToken()
                    throw APIError.unauthorized
                }
                throw APIError.serverError(httpResponse.statusCode)
            }
            
            let decoder = JSONDecoder()
            decoder.dateDecodingStrategy = .iso8601
            
            print("✅ Successfully received data: \(data.count) bytes")
            return try decoder.decode(type, from: data)
        } catch let error as APIError {
            print("❌ API Error: \(error)")
            throw error
        } catch {
            print("❌ Network Error: \(error)")
            throw APIError.networkError(error)
        }
    }
}

// MARK: - CAPI Backend Integration
extension APIService {
    
    // MARK: - Asset Search
    func searchAssets(query: String, limit: Int = 20) async throws -> AssetSearchResponse {
        let endpoint = "/assets/search?query=\(query.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? query)&limit=\(limit)"
        return try await get(endpoint, type: AssetSearchResponse.self)
    }
    
    func getAssetTypes() async throws -> [String] {
        let response: AssetTypesResponse = try await get("/assets/types", type: AssetTypesResponse.self)
        return response.types
    }
    
    // MARK: - Real-time Pricing
    func getPricesByTickers(_ tickers: [String]) async throws -> PriceResponse {
        let tickerString = tickers.joined(separator: ",")
        let endpoint = "/prices?tickers=\(tickerString)"
        return try await get(endpoint, type: PriceResponse.self)
    }
    
    func getPricesByFeedIds(_ feedIds: [String]) async throws -> PriceFeedResponse {
        let feedIdString = feedIds.joined(separator: ",")
        let endpoint = "/prices/feeds?feed_ids=\(feedIdString)"
        return try await get(endpoint, type: PriceFeedResponse.self)
    }
    
    // MARK: - Portfolio Management
    func getUserPortfolio(userId: String) async throws -> UserPortfolioResponse {
        let endpoint = "/users/\(userId)/portfolio"
        return try await get(endpoint, type: UserPortfolioResponse.self)
    }
    
    func addAssetToPortfolio(userId: String, request: AddAssetToPortfolioRequest) async throws -> MessageResponse {
        let endpoint = "/users/\(userId)/portfolio/assets"
        return try await post(endpoint, body: request, responseType: MessageResponse.self)
    }
    
    // MARK: - Current User Portfolio (Simplified)
    func addAssetToCurrentUserPortfolio(request: AddAssetToPortfolioRequest) async throws -> MessageResponse {
        return try await post("/portfolio/assets", body: request, responseType: MessageResponse.self)
    }
    
    func updatePortfolioAsset(userId: String, assetId: String, request: UpdateUserAssetRequest) async throws -> MessageResponse {
        let endpoint = "/users/\(userId)/portfolio/assets/\(assetId)"
        return try await put(endpoint, body: request, responseType: MessageResponse.self)
    }
    
    func removeAssetFromPortfolio(userId: String, assetId: String) async throws {
        let endpoint = "/users/\(userId)/portfolio/assets/\(assetId)"
        try await delete(endpoint)
    }
    
    // MARK: - Current User Portfolio
    func getCurrentUserPortfolio() async throws -> UserPortfolioResponse {
        return try await get("/portfolio", type: UserPortfolioResponse.self)
    }
    
    // MARK: - Daily Chart Data
    func getTodayChartData() async throws -> DailyChartResponse {
        return try await get("/portfolio/chart/today", type: DailyChartResponse.self)
    }
    
    func createManualSnapshot() async throws -> SnapshotResponse {
        return try await post("/portfolio/chart/snapshot", body: EmptyRequest(), responseType: SnapshotResponse.self)
    }
    
    // MARK: - Demo Portfolio
    func getDemoPortfolio() async throws -> DemoPortfolioResponse {
        return try await get("/portfolio/demo", type: DemoPortfolioResponse.self)
    }
    
    // MARK: - Health Check
    func healthCheck() async throws -> HealthResponse {
        return try await get("/health", type: HealthResponse.self)
    }
}

// MARK: - Response Models for CAPI Backend
struct AssetSearchResponse: Codable {
    let assets: [AssetInfo]
    let totalCount: Int
    let query: String
    
    enum CodingKeys: String, CodingKey {
        case assets
        case totalCount = "total_count"
        case query
    }
}

struct AssetInfo: Codable {
    let priceFeedId: String
    let symbol: String
    let base: String
    let quoteCurrency: String
    let assetType: String
    let description: String
    let displaySymbol: String
    
    enum CodingKeys: String, CodingKey {
        case priceFeedId = "price_feed_id"
        case symbol, base
        case quoteCurrency = "quote_currency"
        case assetType = "asset_type"
        case description
        case displaySymbol = "display_symbol"
    }
}

struct AssetTypesResponse: Codable {
    let types: [String]
}

struct PriceResponse: Codable {
    let prices: [String: PriceInfo]
    let timestamp: String
}

struct PriceInfo: Codable {
    let ticker: String
    let price: String
    let timestamp: String
    let confidence: String?
}

struct PriceFeedResponse: Codable {
    let prices: [String: PriceFeedInfo]
    let timestamp: String
}

struct PriceFeedInfo: Codable {
    let feedId: String
    let price: String
    let timestamp: String
    let confidence: String?
    
    enum CodingKeys: String, CodingKey {
        case feedId = "feed_id"
        case price, timestamp, confidence
    }
}

struct UserPortfolioResponse: Codable {
    let userId: String
    let totalValue: String
    let totalInvested: String
    let profitLoss: String
    let profitLossPercent: String
    let dailyChange: String
    let dailyChangePercent: String
    let assets: [UserPortfolioAsset]
    let lastUpdated: String
    
    enum CodingKeys: String, CodingKey {
        case userId = "user_id"
        case totalValue = "total_value"
        case totalInvested = "total_invested"
        case profitLoss = "profit_loss"
        case profitLossPercent = "profit_loss_percent"
        case dailyChange = "daily_change"
        case dailyChangePercent = "daily_change_percent"
        case assets
        case lastUpdated = "last_updated"
    }
}

struct UserPortfolioAsset: Codable {
    let id: String
    let ticker: String
    let name: String
    let quantity: String
    let averagePrice: String
    let currentPrice: String
    let totalValue: String
    let profitLoss: String
    let profitLossPercent: String
    let createdAt: String
    
    enum CodingKeys: String, CodingKey {
        case id, ticker, name, quantity
        case averagePrice = "average_price"
        case currentPrice = "current_price"
        case totalValue = "total_value"
        case profitLoss = "profit_loss"
        case profitLossPercent = "profit_loss_percent"
        case createdAt = "created_at"
    }
}

struct UserAssetResponse: Codable {
    let id: String
    let assetId: String
    let quantity: String
    let averagePrice: String
    let totalInvested: String
    let currentPrice: String?
    let totalValue: String?
    let profitLoss: String?
    let profitLossPercent: String?
    
    enum CodingKeys: String, CodingKey {
        case id
        case assetId = "asset_id"
        case quantity
        case averagePrice = "average_price"
        case totalInvested = "total_invested"
        case currentPrice = "current_price"
        case totalValue = "total_value"
        case profitLoss = "profit_loss"
        case profitLossPercent = "profit_loss_percent"
    }
}

struct PortfolioSummary: Codable {
    let totalValue: String
    let totalInvested: String
    let profitLoss: String
    let profitLossPercent: String
    let assetCount: Int
    let lastUpdated: String
    
    enum CodingKeys: String, CodingKey {
        case totalValue = "total_value"
        case totalInvested = "total_invested"
        case profitLoss = "profit_loss"
        case profitLossPercent = "profit_loss_percent"
        case assetCount = "asset_count"
        case lastUpdated = "last_updated"
    }
}

struct CreateUserAssetRequest: Codable {
    let assetId: String
    let quantity: String
    let averagePrice: String
    
    enum CodingKeys: String, CodingKey {
        case assetId = "asset_id"
        case quantity
        case averagePrice = "average_price"
    }
}

struct AddAssetToPortfolioRequest: Codable {
    let ticker: String
    let name: String
    let quantity: Decimal  
    let averagePrice: Decimal
    
    enum CodingKeys: String, CodingKey {
        case ticker, name, quantity
        case averagePrice = "average_price"
    }
}

struct UpdateUserAssetRequest: Codable {
    let quantity: String?
    let averagePrice: String?
    
    enum CodingKeys: String, CodingKey {
        case quantity
        case averagePrice = "average_price"
    }
}

struct MessageResponse: Codable {
    let message: String
}

struct DemoPortfolioResponse: Codable {
    let totalValue: String
    let totalInvested: String
    let profitLoss: String
    let profitLossPercent: String
    let dailyChange: String
    let dailyChangePercent: String
    let assets: [DemoAsset]
    let lastUpdated: String
    
    enum CodingKeys: String, CodingKey {
        case totalValue = "total_value"
        case totalInvested = "total_invested"
        case profitLoss = "profit_loss"
        case profitLossPercent = "profit_loss_percent"
        case dailyChange = "daily_change"
        case dailyChangePercent = "daily_change_percent"
        case assets
        case lastUpdated = "last_updated"
    }
}

struct DemoAsset: Codable {
    let id: String
    let ticker: String
    let name: String
    let quantity: String
    let averagePrice: String
    let currentPrice: String
    let totalValue: String
    let profitLoss: String
    let profitLossPercent: String
    let createdAt: String
    
    enum CodingKeys: String, CodingKey {
        case id, ticker, name, quantity
        case averagePrice = "average_price"
        case currentPrice = "current_price"
        case totalValue = "total_value"
        case profitLoss = "profit_loss"
        case profitLossPercent = "profit_loss_percent"
        case createdAt = "created_at"
    }
}

struct HealthResponse: Codable {
    let status: String
    let timestamp: String
    let version: String
    let services: [String: String]
}

// MARK: - Daily Chart Data Models
struct DailyChartResponse: Codable, Equatable {
    let userId: String
    let date: String
    let snapshots: [DailyChartPoint]
    let currentTime: String
    let isRealTime: Bool
    
    enum CodingKeys: String, CodingKey {
        case userId = "user_id"
        case date, snapshots
        case currentTime = "current_time"
        case isRealTime = "is_real_time"
    }
}

struct DailyChartPoint: Codable, Equatable {
    let time: String
    let portfolioValue: String
    let profitLossPercent: String
    let dailyChange: String
    let dailyChangePercent: String
    let isCurrentTime: Bool
    
    enum CodingKeys: String, CodingKey {
        case time
        case portfolioValue = "portfolio_value"
        case profitLossPercent = "profit_loss_percent"
        case dailyChange = "daily_change"
        case dailyChangePercent = "daily_change_percent"
        case isCurrentTime = "is_current_time"
    }
}

struct SnapshotResponse: Codable {
    let message: String
    let snapshot: SnapshotData
}

struct SnapshotData: Codable {
    let id: String
    let time: String
    let portfolioValue: String
    let dailyChange: String
    let dailyChangePercent: String
    
    enum CodingKeys: String, CodingKey {
        case id, time
        case portfolioValue = "portfolio_value"
        case dailyChange = "daily_change"
        case dailyChangePercent = "daily_change_percent"
    }
}

struct EmptyRequest: Codable {}

// MARK: - Mock Data Handling
extension APIService {
    private func handleMockRequest<T: Codable>(
        endpoint: String,
        method: String,
        body: Any? = nil,
        type: T.Type
    ) async throws -> T {
        // Simulate network delay
        try await Task.sleep(nanoseconds: UInt64.random(in: 500_000_000...1_500_000_000))
        
        // Handle different endpoints
        switch (method, endpoint) {
        case ("POST", "/auth/login"), ("POST", "/auth/register"):
            return mockAuthResponse() as! T
            
        case ("GET", "/auth/me"):
            return mockUserProfile() as! T
            
        case ("GET", "/portfolio"):
            return Portfolio.sample as! T
            
        case ("POST", "/portfolio/assets"):
            return mockCreateAssetResponse() as! T
            
        case ("GET", let path) where path.contains("/market/price"):
            return mockMarketData() as! T
            
        case ("POST", "/pro/dca-simulation"):
            return mockDCASimulation() as! T
            
        case ("GET", "/pro/hedging-recommendations"):
            return mockRecommendations() as! T
            
        default:
            throw APIError.notFound
        }
    }
    
    private func mockAuthResponse() -> AuthResponse {
        return AuthResponse(
            accessToken: "mock_jwt_token_\(UUID().uuidString)",
            tokenType: "Bearer",
            expiresIn: 86400,
            user: UserProfile(
                id: UUID(),
                email: "user@example.com",
                subscriptionTier: .free
            )
        )
    }
    
    private func mockUserProfile() -> UserProfile {
        return UserProfile(
            id: UUID(),
            email: "user@example.com",
            subscriptionTier: .free
        )
    }
    
    private func mockCreateAssetResponse() -> AssetWithPrice {
        return AssetWithPrice(
            id: UUID(),
            name: "New Asset",
            ticker: "NEW",
            quantity: 1.0,
            averagePrice: 100.0,
            currentPrice: 105.0,
            totalValue: 105.0,
            profitLoss: 5.0,
            profitLossPercent: 5.0
        )
    }
    
    private func mockMarketData() -> MarketPriceResponse {
        return MarketPriceResponse(prices: [
            "AAPL": MarketData(
                ticker: "AAPL",
                currentPrice: 175.50,
                change24h: 2.3,
                volume24h: 89234567,
                marketCap: 2800000000000,
                lastUpdated: Date()
            ),
            "BTC": MarketData(
                ticker: "BTC",
                currentPrice: 43250.00,
                change24h: 1.2,
                volume24h: 25000000000,
                marketCap: 850000000000,
                lastUpdated: Date()
            )
        ])
    }
    
    private func mockDCASimulation() -> DCASimulationResult {
        return DCASimulationResult(
            totalInvested: 12000.0,
            finalValue: 14567.89,
            totalReturn: 2567.89,
            returnPercentage: 21.4,
            chartData: (0..<12).map { month in
                DCADataPoint(
                    date: Calendar.current.date(byAdding: .month, value: month, to: Date())!,
                    investedAmount: Decimal(1000 * (month + 1)),
                    portfolioValue: Decimal(1000 * (month + 1)) * Decimal.random(in: 0.9...1.3),
                    price: Decimal.random(in: 140...180)
                )
            }
        )
    }
    
    private func mockRecommendations() -> RecommendationResponse {
        return RecommendationResponse(recommendations: [
            AssetRecommendationDto(
                ticker: "TLT",
                name: "iShares 20+ Year Treasury Bond ETF",
                recommendationType: .hedge,
                confidenceScore: 0.85,
                reasoning: "Treasury bonds provide negative correlation with tech stocks",
                currentPrice: 89.45
            ),
            AssetRecommendationDto(
                ticker: "VTI",
                name: "Vanguard Total Stock Market ETF",
                recommendationType: .diversify,
                confidenceScore: 0.92,
                reasoning: "Broad market exposure reduces concentration risk",
                currentPrice: 245.67
            )
        ])
    }
}

// MARK: - API Errors
enum APIError: Error, LocalizedError {
    case invalidURL
    case invalidResponse
    case unauthorized
    case notFound
    case serverError(Int)
    case networkError(Error)
    case decodingError(Error)
    
    var errorDescription: String? {
        switch self {
        case .invalidURL:
            return "잘못된 URL입니다."
        case .invalidResponse:
            return "서버 응답이 올바르지 않습니다."
        case .unauthorized:
            return "인증이 필요합니다. 다시 로그인해주세요."
        case .notFound:
            return "요청한 리소스를 찾을 수 없습니다."
        case .serverError(let code):
            return "서버 오류가 발생했습니다. (코드: \(code))"
        case .networkError(let error):
            return "네트워크 오류: \(error.localizedDescription)"
        case .decodingError(let error):
            return "데이터 파싱 오류: \(error.localizedDescription)"
        }
    }
}