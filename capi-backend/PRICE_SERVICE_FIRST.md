# 🎯 실시간 가격 서비스 우선 구현 가이드

## 📖 개요

인증 시스템보다 **실시간 가격 기능을 먼저 구현**하여 iOS 앱과의 연동을 빠르게 테스트하고 핵심 기능을 검증하는 전략입니다.

---

## 🚀 Phase 1A: 공개 가격 API (인증 없음)

### **구현할 엔드포인트**
```rust
GET /api/prices?tickers=BTC,ETH,AAPL
GET /api/portfolio/demo
GET /health
```

### **파일 구조**
```
src/
├── handlers/
│   ├── mod.rs
│   ├── prices.rs     // 가격 조회 핸들러
│   └── portfolio.rs  // 데모 포트폴리오 핸들러
├── routes/
│   └── mod.rs        // 라우터 설정
└── main.rs           // 서버 시작점
```

### **prices.rs 구현**
```rust
use axum::{extract::Query, Json};
use serde::{Deserialize, Serialize};
use crate::{services::PythService, utils::Result};

#[derive(Debug, Deserialize)]
pub struct PriceQuery {
    pub tickers: String, // "BTC,ETH,AAPL"
}

#[derive(Debug, Serialize)]
pub struct PriceResponse {
    pub prices: std::collections::HashMap<String, PriceInfo>,
    pub timestamp: chrono::DateTime<chrono::Utc>,
}

#[derive(Debug, Serialize)]
pub struct PriceInfo {
    pub ticker: String,
    pub price: String,        // Decimal as string for iOS
    pub timestamp: chrono::DateTime<chrono::Utc>,
    pub confidence: Option<String>,
}

/// 공개 가격 조회 엔드포인트 (인증 불필요)
pub async fn get_prices(Query(params): Query<PriceQuery>) -> Result<Json<PriceResponse>> {
    let pyth_service = PythService::new();
    
    // 티커 파싱
    let tickers: Vec<String> = params.tickers
        .split(',')
        .map(|s| s.trim().to_uppercase())
        .collect();
    
    // Pyth Network에서 실시간 가격 조회
    let price_updates = pyth_service.get_latest_prices(&tickers).await?;
    
    // 응답 포맷 변환
    let mut prices = std::collections::HashMap::new();
    for update in price_updates {
        prices.insert(
            update.ticker.to_string(),
            PriceInfo {
                ticker: update.ticker.to_string(),
                price: update.price.to_string(),
                timestamp: update.timestamp,
                confidence: update.confidence.map(|c| c.to_string()),
            }
        );
    }
    
    Ok(Json(PriceResponse {
        prices,
        timestamp: chrono::Utc::now(),
    }))
}
```

### **portfolio.rs 구현**
```rust
use axum::Json;
use serde::Serialize;
use crate::{models::AssetWithPrice, utils::Result};

#[derive(Debug, Serialize)]
pub struct DemoPortfolioResponse {
    pub total_value: String,
    pub total_invested: String, 
    pub profit_loss: String,
    pub profit_loss_percent: String,
    pub assets: Vec<DemoAsset>,
    pub last_updated: chrono::DateTime<chrono::Utc>,
}

#[derive(Debug, Serialize)]
pub struct DemoAsset {
    pub ticker: String,
    pub name: String,
    pub quantity: String,
    pub average_price: String,
    pub current_price: String,
    pub total_value: String,
    pub profit_loss: String,
    pub profit_loss_percent: String,
}

/// 데모 포트폴리오 엔드포인트 (하드코딩된 자산)
pub async fn get_demo_portfolio() -> Result<Json<DemoPortfolioResponse>> {
    let pyth_service = PythService::new();
    
    // 하드코딩된 데모 자산들
    let demo_assets = vec![
        ("BTC", "Bitcoin", "0.5", "42000.0"),
        ("ETH", "Ethereum", "2.0", "2500.0"),
        ("AAPL", "Apple Inc.", "10.0", "180.0"),
    ];
    
    let tickers: Vec<String> = demo_assets.iter()
        .map(|(ticker, _, _, _)| ticker.to_string())
        .collect();
    
    // 실시간 가격 조회
    let price_updates = pyth_service.get_latest_prices(&tickers).await?;
    let mut price_map = std::collections::HashMap::new();
    for update in price_updates {
        price_map.insert(update.ticker.to_string(), update.price);
    }
    
    // 데모 포트폴리오 계산
    let mut total_value = rust_decimal::Decimal::ZERO;
    let mut total_invested = rust_decimal::Decimal::ZERO;
    let mut assets = Vec::new();
    
    for (ticker, name, quantity_str, avg_price_str) in demo_assets {
        let quantity = rust_decimal::Decimal::from_str(quantity_str).unwrap();
        let avg_price = rust_decimal::Decimal::from_str(avg_price_str).unwrap();
        let current_price = price_map.get(ticker).copied().unwrap_or(avg_price);
        
        let asset_value = quantity * current_price;
        let invested = quantity * avg_price;
        let profit_loss = asset_value - invested;
        let profit_loss_percent = if invested > rust_decimal::Decimal::ZERO {
            (profit_loss / invested) * rust_decimal::Decimal::from(100)
        } else {
            rust_decimal::Decimal::ZERO
        };
        
        total_value += asset_value;
        total_invested += invested;
        
        assets.push(DemoAsset {
            ticker: ticker.to_string(),
            name: name.to_string(),
            quantity: quantity.to_string(),
            average_price: avg_price.to_string(),
            current_price: current_price.to_string(),
            total_value: asset_value.to_string(),
            profit_loss: profit_loss.to_string(),
            profit_loss_percent: profit_loss_percent.to_string(),
        });
    }
    
    let total_profit_loss = total_value - total_invested;
    let total_profit_loss_percent = if total_invested > rust_decimal::Decimal::ZERO {
        (total_profit_loss / total_invested) * rust_decimal::Decimal::from(100)
    } else {
        rust_decimal::Decimal::ZERO
    };
    
    Ok(Json(DemoPortfolioResponse {
        total_value: total_value.to_string(),
        total_invested: total_invested.to_string(),
        profit_loss: total_profit_loss.to_string(),
        profit_loss_percent: total_profit_loss_percent.to_string(),
        assets,
        last_updated: chrono::Utc::now(),
    }))
}
```

---

## 🔧 Phase 1B: 서버 설정 및 라우터

### **main.rs 수정**
```rust
use axum::{
    routing::{get, post},
    Router,
};
use tower_http::cors::CorsLayer;

mod handlers;
mod routes;

#[tokio::main]
async fn main() -> Result<(), Box<dyn std::error::Error>> {
    // 설정 초기화
    capi_backend::config::Config::init()?;
    
    // Pyth 서비스 초기화
    capi_backend::services::PythService::init()?;
    
    // 로깅 설정
    tracing_subscriber::init();
    
    // 라우터 설정
    let app = Router::new()
        .route("/api/prices", get(handlers::prices::get_prices))
        .route("/api/portfolio/demo", get(handlers::portfolio::get_demo_portfolio))
        .route("/health", get(health_check))
        .layer(CorsLayer::permissive()); // iOS 앱 연동을 위한 CORS
    
    // 서버 시작
    let addr = "127.0.0.1:8080";
    tracing::info!("Server starting on {}", addr);
    
    axum::Server::bind(&addr.parse()?)
        .serve(app.into_make_service())
        .await?;
    
    Ok(())
}

async fn health_check() -> &'static str {
    "OK"
}
```

---

## 📱 Phase 1C: iOS 앱 연동 테스트

### **iOS APIService 수정**
```swift
// APIService.swift
extension APIService {
    
    func getRealtimePrices(tickers: [String]) async throws -> [String: PriceInfo] {
        let tickerString = tickers.joined(separator: ",")
        let url = URL(string: "\(baseURL)/api/prices?tickers=\(tickerString)")!
        
        let (data, _) = try await URLSession.shared.data(from: url)
        let response = try JSONDecoder().decode(PriceResponse.self, from: data)
        
        return response.prices
    }
    
    func getDemoPortfolio() async throws -> DemoPortfolio {
        let url = URL(string: "\(baseURL)/api/portfolio/demo")!
        
        let (data, _) = try await URLSession.shared.data(from: url)
        let portfolio = try JSONDecoder().decode(DemoPortfolio.self, from: data)
        
        return portfolio
    }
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

struct DemoPortfolio: Codable {
    let totalValue: String
    let totalInvested: String
    let profitLoss: String
    let profitLossPercent: String
    let assets: [DemoAsset]
    let lastUpdated: String
    
    enum CodingKeys: String, CodingKey {
        case totalValue = "total_value"
        case totalInvested = "total_invested"
        case profitLoss = "profit_loss"
        case profitLossPercent = "profit_loss_percent"
        case assets, lastUpdated = "last_updated"
    }
}
```

### **DashboardView 테스트**
```swift
// DashboardView.swift 수정
struct DashboardView: View {
    @State private var demoPortfolio: DemoPortfolio?
    @State private var isLoading = false
    
    var body: some View {
        VStack {
            if let portfolio = demoPortfolio {
                // 실제 Rust 백엔드 데이터로 UI 렌더링
                PortfolioHeaderView(portfolio: portfolio)
                // ...
            } else if isLoading {
                ProgressView("Loading real-time prices...")
            }
        }
        .task {
            await loadDemoPortfolio()
        }
    }
    
    private func loadDemoPortfolio() async {
        isLoading = true
        do {
            demoPortfolio = try await APIService.shared.getDemoPortfolio()
        } catch {
            print("Failed to load demo portfolio: \(error)")
        }
        isLoading = false
    }
}
```

---

## ✅ 테스트 체크리스트

### **백엔드 테스트**
- [ ] `cargo run`으로 서버 시작
- [ ] `curl "http://localhost:8080/api/prices?tickers=BTC,ETH"` 테스트
- [ ] `curl "http://localhost:8080/api/portfolio/demo"` 테스트
- [ ] Pyth Network 연결 상태 확인

### **iOS 연동 테스트**
- [ ] 실제 가격 데이터가 차트에 표시되는지 확인
- [ ] 네트워크 에러 시 적절한 에러 메시지 표시
- [ ] 로딩 상태 UI 동작 확인
- [ ] 데이터 새로고침 기능 테스트

### **성능 테스트**
- [ ] API 응답 시간 측정 (< 500ms 목표)
- [ ] 동시 요청 처리 확인
- [ ] 메모리 사용량 모니터링

---

## 🔄 다음 단계

1. **✅ Phase 1 완료 후**
   - 실제 Pyth 데이터로 iOS 앱 동작 확인
   - 사용자 피드백 수집

2. **Phase 2 준비**
   - JWT 인증 시스템 구현
   - 사용자별 포트폴리오 관리
   - Protected endpoints 추가

3. **점진적 확장**
   - 공개 API → 데모 포트폴리오 → 실제 사용자 인증
   - 각 단계별로 iOS 앱과 동기화

---

**이 접근법의 장점**: 눈으로 바로 확인할 수 있는 결과물, 핵심 기능 검증, iOS 통신 테스트 모두 한 번에! 🚀