# Backend Specification - 포트폴리오 트래커 API

## 📋 프로젝트 개요

- **백엔드 스택**: Rust + PostgreSQL
- **API 유형**: RESTful API
- **인증**: JWT Bearer Token
- **데이터베이스**: PostgreSQL with UUID primary keys
- **보안**: Keychain 저장 (iOS), bcrypt 패스워드 해싱

---

## 🗄️ 데이터베이스 스키마

### 1. Users 테이블
```sql
CREATE TABLE users (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    email VARCHAR(255) UNIQUE NOT NULL,
    password_hash VARCHAR(255) NOT NULL,
    subscription_tier VARCHAR(20) DEFAULT 'free' CHECK (subscription_tier IN ('free', 'pro')),
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);
```

### 2. Asset Types 테이블
```sql
CREATE TABLE asset_types (
    id SERIAL PRIMARY KEY,
    name VARCHAR(50) NOT NULL, -- '주식', '암호화폐', '직접입력'
    category VARCHAR(50) NOT NULL -- 'stock', 'crypto', 'custom'
);

-- 기본 데이터 삽입
INSERT INTO asset_types (name, category) VALUES 
('주식', 'stock'),
('암호화폐', 'crypto'),
('직접입력', 'custom');
```

### 3. Portfolio Assets 테이블
```sql
CREATE TABLE portfolio_assets (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    asset_type_id INTEGER REFERENCES asset_types(id),
    name VARCHAR(255) NOT NULL, -- 'Apple Inc.', 'Bitcoin'
    ticker VARCHAR(20) NOT NULL, -- 'AAPL', 'BTC'
    quantity DECIMAL(20, 8) NOT NULL, -- 보유 수량
    average_price DECIMAL(20, 8) NOT NULL, -- 평단가
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);
```

### 4. Market Data 테이블 (실시간 시세 캐싱)
```sql
CREATE TABLE market_data (
    id SERIAL PRIMARY KEY,
    ticker VARCHAR(20) UNIQUE NOT NULL,
    current_price DECIMAL(20, 8) NOT NULL,
    change_24h DECIMAL(10, 4), -- 24시간 변화율 (%)
    volume_24h DECIMAL(30, 8),
    market_cap DECIMAL(30, 8),
    last_updated TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);
```

### 5. DCA Simulations 테이블 (PRO 기능)
```sql
CREATE TABLE dca_simulations (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    ticker VARCHAR(20) NOT NULL,
    investment_amount DECIMAL(20, 8) NOT NULL, -- 월 투자액
    investment_period INTEGER NOT NULL, -- 투자 기간 (개월)
    start_date DATE NOT NULL,
    simulation_result JSONB, -- 시뮬레이션 결과 데이터
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);
```

### 6. Asset Recommendations 테이블 (PRO 기능)
```sql
CREATE TABLE asset_recommendations (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    recommended_ticker VARCHAR(20) NOT NULL,
    recommendation_type VARCHAR(50) NOT NULL, -- 'hedge', 'diversify', 'growth'
    confidence_score DECIMAL(3, 2), -- 0.00 ~ 1.00
    reasoning TEXT,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);
```

### 7. 인덱스 생성
```sql
CREATE INDEX idx_portfolio_assets_user_id ON portfolio_assets(user_id);
CREATE INDEX idx_market_data_ticker ON market_data(ticker);
CREATE INDEX idx_dca_simulations_user_id ON dca_simulations(user_id);
CREATE INDEX idx_asset_recommendations_user_id ON asset_recommendations(user_id);
```

---

## 🦀 Rust 모델 구조

### Core Domain Models

```rust
// models/user.rs
use serde::{Deserialize, Serialize};
use sqlx::types::{Uuid, chrono::{DateTime, Utc}};

#[derive(Debug, Clone, Serialize, Deserialize, sqlx::FromRow)]
pub struct User {
    pub id: Uuid,
    pub email: String,
    #[serde(skip_serializing)] // 보안상 응답에서 제외
    pub password_hash: String,
    pub subscription_tier: SubscriptionTier,
    pub created_at: DateTime<Utc>,
    pub updated_at: DateTime<Utc>,
}

#[derive(Debug, Clone, Serialize, Deserialize, sqlx::Type)]
#[sqlx(type_name = "text", rename_all = "lowercase")]
pub enum SubscriptionTier {
    Free,
    Pro,
}

// models/asset.rs
#[derive(Debug, Clone, Serialize, Deserialize, sqlx::FromRow)]
pub struct PortfolioAsset {
    pub id: Uuid,
    pub user_id: Uuid,
    pub asset_type_id: Option<i32>,
    pub name: String,
    pub ticker: String,
    pub quantity: rust_decimal::Decimal,
    pub average_price: rust_decimal::Decimal,
    pub created_at: DateTime<Utc>,
    pub updated_at: DateTime<Utc>,
}

#[derive(Debug, Clone, Serialize, Deserialize, sqlx::FromRow)]
pub struct AssetType {
    pub id: i32,
    pub name: String,    // "주식", "암호화폐"
    pub category: String, // "stock", "crypto"
}

// models/market.rs
#[derive(Debug, Clone, Serialize, Deserialize, sqlx::FromRow)]
pub struct MarketData {
    pub id: i32,
    pub ticker: String,
    pub current_price: rust_decimal::Decimal,
    pub change_24h: Option<rust_decimal::Decimal>,
    pub volume_24h: Option<rust_decimal::Decimal>,
    pub market_cap: Option<rust_decimal::Decimal>,
    pub last_updated: DateTime<Utc>,
}
```

---

## 🌐 API 엔드포인트 명세

### Authentication API

#### POST /auth/register
**요청**:
```json
{
  "email": "user@example.com",
  "password": "securepassword"
}
```

**응답**:
```json
{
  "access_token": "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9...",
  "token_type": "Bearer",
  "expires_in": 86400,
  "user": {
    "id": "550e8400-e29b-41d4-a716-446655440000",
    "email": "user@example.com",
    "subscription_tier": "free"
  }
}
```

#### POST /auth/login
**요청/응답**: 회원가입과 동일

#### GET /auth/me
**헤더**: `Authorization: Bearer <token>`
**응답**:
```json
{
  "id": "550e8400-e29b-41d4-a716-446655440000",
  "email": "user@example.com",
  "subscription_tier": "free"
}
```

### Portfolio API

#### GET /portfolio
**헤더**: `Authorization: Bearer <token>`
**응답**:
```json
{
  "total_value": 12345.67,
  "daily_change": 234.56,
  "daily_change_percent": 1.94,
  "assets": [
    {
      "id": "asset-uuid-1",
      "name": "Apple Inc.",
      "ticker": "AAPL",
      "quantity": 10.0,
      "average_price": 150.00,
      "current_price": 175.50,
      "total_value": 1755.00,
      "profit_loss": 255.00,
      "profit_loss_percent": 17.0
    }
  ]
}
```

#### POST /portfolio/assets
**헤더**: `Authorization: Bearer <token>`
**요청**:
```json
{
  "name": "Apple Inc.",
  "ticker": "AAPL",
  "asset_type_id": 1,
  "quantity": 10.0,
  "average_price": 150.00
}
```

#### PUT /portfolio/assets/{id}
**헤더**: `Authorization: Bearer <token>`
**요청**:
```json
{
  "name": "Apple Inc.",
  "ticker": "AAPL",
  "quantity": 15.0,
  "average_price": 155.00
}
```

#### DELETE /portfolio/assets/{id}
**헤더**: `Authorization: Bearer <token>`
**응답**: `204 No Content`

### Market Data API

#### GET /market/price?tickers=AAPL,BTC,TSLA
**응답**:
```json
{
  "prices": {
    "AAPL": {
      "ticker": "AAPL",
      "current_price": 175.50,
      "change_24h": 2.3,
      "volume_24h": 89234567,
      "market_cap": 2800000000000,
      "last_updated": "2025-07-29T10:30:00Z"
    }
  }
}
```

#### GET /market/news?ticker=AAPL&limit=10
**응답**:
```json
{
  "articles": [
    {
      "title": "Apple Reports Strong Q3 Earnings",
      "summary": "Apple exceeded expectations with revenue growth...",
      "url": "https://example.com/news/apple-earnings",
      "published_at": "2025-07-29T09:00:00Z",
      "source": "Financial Times"
    }
  ]
}
```

### PRO Features API (구독 필요)

#### POST /pro/dca-simulation
**헤더**: `Authorization: Bearer <token>`
**요청**:
```json
{
  "ticker": "AAPL",
  "investment_amount": 1000.0,
  "investment_period": 12,
  "start_date": "2024-01-01"
}
```

**응답**:
```json
{
  "total_invested": 12000.0,
  "final_value": 14567.89,
  "total_return": 2567.89,
  "return_percentage": 21.4,
  "chart_data": [
    {
      "date": "2024-01-01",
      "invested_amount": 1000.0,
      "portfolio_value": 1000.0,
      "price": 150.0
    }
  ]
}
```

#### GET /pro/hedging-recommendations
**헤더**: `Authorization: Bearer <token>`
**응답**:
```json
{
  "recommendations": [
    {
      "ticker": "TLT",
      "name": "iShares 20+ Year Treasury Bond ETF",
      "recommendation_type": "hedge",
      "confidence_score": 0.85,
      "reasoning": "Treasury bonds provide negative correlation with tech stocks",
      "current_price": 89.45
    }
  ]
}
```

---

## 🔐 JWT 인증 구조

### JWT Claims 구조
```rust
#[derive(Debug, Serialize, Deserialize)]
pub struct Claims {
    pub sub: String,        // User ID (UUID)
    pub email: String,      // User email
    pub subscription_tier: String, // "free" or "pro"
    pub exp: usize,         // Expiration timestamp
    pub iat: usize,         // Issued at timestamp
}
```

### 토큰 검증 미들웨어
- 모든 보호된 라우트에서 JWT 토큰 검증
- `Authorization: Bearer <token>` 헤더 필수
- 토큰 만료 시 401 Unauthorized 응답
- PRO 기능은 subscription_tier 추가 검증

---

## 🛠️ 구현 권장사항

### 백엔드 프레임워크
- **웹 프레임워크**: Axum 또는 Actix-web
- **데이터베이스**: SQLx (컴파일 타임 검증)
- **인증**: jsonwebtoken crate
- **패스워드 해싱**: bcrypt
- **환경 변수**: dotenv

### API 응답 포맷
- 성공: HTTP 200/201 + JSON 데이터
- 실패: HTTP 4xx/5xx + 에러 메시지
- 일관된 에러 응답 구조:
```json
{
  "error": "validation_failed",
  "message": "Invalid email format",
  "details": { ... }
}
```

### 외부 API 연동
- **주식 시세**: Alpha Vantage, IEX Cloud, Finnhub
- **암호화폐 시세**: CoinGecko, CoinMarketCap
- **뉴스**: NewsAPI, Alpha Vantage News

### 성능 최적화
- Market data 캐싱 (Redis 권장)
- Database connection pooling
- Rate limiting (외부 API 호출)
- Background jobs (시세 업데이트)

---

## 📚 추가 고려사항

1. **에러 핸들링**: 사용자 친화적 에러 메시지
2. **로깅**: 구조화된 로깅 (slog 또는 tracing)
3. **테스팅**: 단위 테스트 및 통합 테스트
4. **문서화**: OpenAPI/Swagger 문서 자동 생성
5. **배포**: Docker 컨테이너화
6. **모니터링**: 헬스 체크 엔드포인트

이 문서는 iOS 앱 개발과 동시에 백엔드 구현 시 참조 문서로 사용됩니다.