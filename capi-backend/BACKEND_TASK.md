# CAPI Backend - 개발 현황 및 작업 계획

## 📋 프로젝트 개요

**CAPI Backend**는 실시간 포트폴리오 추적을 위한 Rust 기반 고성능 백엔드 서버입니다.

- **언어**: Rust (zero-cost abstractions)
- **프레임워크**: Axum (고성능 웹 프레임워크)
- **데이터 소스**: Pyth Network (실시간 암호화폐/주식 가격)
- **포트**: 8080
- **아키텍처**: RESTful API + 실시간 데이터 스트리밍

## 🏗️ 현재 아키텍처

```
┌─────────────────┐    ┌─────────────────┐    ┌─────────────────┐
│   iOS SwiftUI   │    │  Rust Backend   │    │ Pyth Network    │
│                 │◄──►│                 │◄──►│                 │
│ - Portfolio UI  │    │ - RESTful API   │    │ - Real-time     │
│ - Asset Search  │    │ - Price Engine  │    │   Price Feeds   │
│ - Real-time     │    │ - Portfolio     │    │ - 600+ Assets   │
│   Updates       │    │   Calculation   │    │ - Multi-pair    │
└─────────────────┘    └─────────────────┘    └─────────────────┘
                                │
                                ▼
                       ┌─────────────────┐
                       │   PostgreSQL    │
                       │    (연동완료)    │
                       │ - User Data     │
                       │ - Portfolio     │
                       │ - Transactions  │
                       └─────────────────┘
```

## ✅ 완성된 API 엔드포인트

### 🔐 인증 시스템 (JWT)

- `POST /auth/register` - 사용자 회원가입
- `POST /auth/login` - 사용자 로그인  
- `GET /auth/me` - 현재 사용자 정보 (보호됨)
- `POST /auth/refresh` - JWT 토큰 갱신 (보호됨)
- `POST /auth/logout` - 로그아웃 (보호됨)

### 📊 포트폴리오 관리

- `GET /api/portfolio` - 현재 사용자 포트폴리오 (실시간 가격, 보호됨)
- `POST /api/portfolio/assets` - 현재 사용자 자산 추가 (보호됨)
- `GET /api/users/{user_id}/portfolio` - 특정 사용자 포트폴리오 (보호됨)
- `POST /api/users/{user_id}/portfolio/assets` - 자산 추가 (보호됨)
- `PUT /api/users/{user_id}/portfolio/assets/{asset_id}` - 자산 수정 (보호됨)
- `DELETE /api/users/{user_id}/portfolio/assets/{asset_id}` - 자산 삭제 (보호됨)
- `GET /api/portfolio/demo` - 데모 포트폴리오 (공개)

### 🔍 자산 검색 및 가격 정보

- `GET /api/assets/search?query={ticker}` - 동적 자산 검색 (600+ 자산, 공개)
- `GET /api/assets/types` - 자산 유형 목록 (공개)
- `GET /api/prices?tickers={BTC,ETH}` - 티커별 실시간 가격 (공개)
- `GET /api/prices/feeds?feed_ids={id1,id2}` - Feed ID별 가격 (공개)
- `GET /api/prices/supported` - 지원 티커 목록 (공개)

### 🏥 시스템

- `GET /health` - 서버 상태 확인
- `GET /` - API 정보

## 🔧 핵심 기능 상세

### 1. 실제 데이터베이스 연동 시스템 ✅

```rust
impl AssetRepository {
    pub async fn find_by_user_id(user_id: Uuid) -> Result<Vec<UserAsset>> {
        let db = DatabasePool::get();
        sqlx::query_as::<_, UserAsset>(
            "SELECT * FROM portfolio_assets WHERE user_id = $1 ORDER BY created_at DESC"
        )
        .bind(user_id)
        .fetch_all(db.inner())
        .await
        .map_err(AppError::Database)
    }

    // 자산 추가 시 Pyth Feed ID 자동 조회 및 저장
    pub async fn create(request: CreateUserAssetRequest) -> Result<UserAsset> {
        // Pyth API에서 최적 Feed ID 조회 후 저장
        let pyth_service = PythService::new();
        let feed_id = pyth_service.get_best_feed_id_for_ticker(&request.ticker).await?;
        // 실제 데이터베이스에 INSERT 쿼리 실행
    }
}
```

### 2. 동적 Feed ID 선택 시스템

```rust
// 하드코딩 없이 최적의 가격 피드 자동 선택
async fn get_best_feed_id_for_ticker(ticker: &str) -> Result<String> {
    // 1. Pyth API에서 해당 티커의 모든 가능한 피드 검색
    // 2. 우선순위 기반 선택:
    //    - 암호화폐: USDT 페어 우선 (BTC/USDT > BTC/USD)
    //    - 주식: USD 페어 (AAPL/USD)
    // 3. 폴백 로직: USDT ↔ USD 상호 대체
}
```

### 2. 실시간 가격 파싱 엔진

```rust
// Pyth Network의 exponential scaling 정확히 처리
fn parse_pyth_price(price_str: &str, expo: i32) -> Decimal {
    // 예: raw_price=6700000000, expo=-8 → $67.00
    let raw_price: i64 = price_str.parse()?;
    let scale_factor = 10^|expo|;
    raw_price / scale_factor
}
```

### 3. 사용자별 포트폴리오 계산 엔진 ✅

```rust
// 데이터베이스에서 실제 사용자 자산 조회 후 실시간 가격으로 계산
pub async fn get_user_portfolio(user_id: Uuid) -> Result<UserPortfolioResponse> {
    // 1. 데이터베이스에서 사용자 자산 조회
    let user_assets = AssetRepository::find_by_user_id(user_id).await?;

    // 2. Pyth Network에서 실시간 가격 조회
    let tickers: Vec<String> = user_assets.iter()
        .map(|asset| asset.ticker.clone()).collect();
    let price_updates = pyth_service.get_latest_prices(&tickers).await?;

    // 3. 실시간 수익/손실 계산
    for db_asset in user_assets {
        let current_price = price_map.get(&db_asset.ticker).unwrap_or(db_asset.average_price);
        let asset_value = db_asset.quantity * current_price;
        let invested = db_asset.quantity * db_asset.average_price;
        let profit_loss = asset_value - invested;
        let profit_loss_percent = calculate_percentage(profit_loss, invested);
    }
}
```

### 4. 포트폴리오 계산 엔진

```rust
// 실시간 수익/손실 계산
for asset in user_assets {
    let current_price = get_real_time_price(asset.ticker).await?;
    let total_value = asset.quantity * current_price;
    let invested = asset.quantity * asset.average_price;
    let profit_loss = total_value - invested;
    let profit_loss_percent = (profit_loss / invested) * 100;
}
```

## 🗄️ 데이터베이스 연동 상세

### PostgreSQL 스키마

```sql
-- 사용자 테이블
CREATE TABLE users (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    email VARCHAR UNIQUE NOT NULL,
    password_hash VARCHAR NOT NULL,
    subscription_tier VARCHAR NOT NULL DEFAULT 'free',
    created_at TIMESTAMP DEFAULT NOW(),
    updated_at TIMESTAMP DEFAULT NOW()
);

-- 포트폴리오 자산 테이블
CREATE TABLE portfolio_assets (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id UUID REFERENCES users(id) ON DELETE CASCADE,
    asset_type_id INTEGER,
    name VARCHAR NOT NULL,
    ticker VARCHAR NOT NULL,
    quantity DECIMAL(20,8) NOT NULL CHECK (quantity > 0),
    average_price DECIMAL(20,8) NOT NULL CHECK (average_price > 0),
    pyth_feed_id VARCHAR, -- Pyth Network Feed ID 저장
    created_at TIMESTAMP DEFAULT NOW(),
    updated_at TIMESTAMP DEFAULT NOW()
);

-- Pyth Feed ID에 대한 인덱스 (빠른 조회)
CREATE INDEX idx_portfolio_assets_pyth_feed_id ON portfolio_assets(pyth_feed_id);
CREATE INDEX idx_portfolio_assets_user_id ON portfolio_assets(user_id);
```

### Repository 패턴 구현

- **AssetRepository**: 포트폴리오 자산 CRUD

  - `find_by_user_id()`: 사용자별 자산 조회
  - `create()`: 새 자산 추가 (Pyth Feed ID 자동 조회)
  - `update()`: 자산 수정 (수량, 평균가 업데이트)
  - `delete()`: 자산 삭제
  - `get_portfolio_summary()`: 포트폴리오 요약 정보

- **UserRepository**: 사용자 관리
  - `create()`: 새 사용자 생성 (bcrypt 패스워드 해싱)
  - `find_by_email()`: 이메일로 사용자 조회
  - `find_by_id()`: ID로 사용자 조회
  - `update_subscription_tier()`: 구독 등급 변경

### 실제 데이터 플로우

1. **자산 추가 시**:

   ```
   사용자 요청 → PythService.get_best_feed_id_for_ticker() → AssetRepository.create() → PostgreSQL INSERT
   ```

2. **포트폴리오 조회 시**:
   ```
   사용자 요청 → AssetRepository.find_by_user_id() → PythService.get_latest_prices() → 실시간 계산 → 응답
   ```

## 📊 API 사용 예시

### 포트폴리오 조회

```bash
curl -X GET "http://localhost:8080/api/portfolio" \
  -H "accept: application/json"

# 응답:
{
  "user_id": "123e4567-e89b-12d3-a456-426614174000",
  "total_value": "46775.25",
  "total_invested": "33250.00",
  "profit_loss": "13525.25",
  "profit_loss_percent": "40.68",
  "daily_change": "13525.25",
  "daily_change_percent": "40.68",
  "assets": [
    {
      "id": "asset-1",
      "ticker": "BTC",
      "name": "Bitcoin",
      "quantity": "0.25",
      "average_price": "45000.0",
      "current_price": "67000.0",
      "total_value": "16750.0",
      "profit_loss": "5500.0",
      "profit_loss_percent": "48.89"
    }
  ],
  "last_updated": "2025-07-30T05:46:33.678Z"
}
```

### 자산 검색

```bash
curl -X GET "http://localhost:8080/api/assets/search?query=bitcoin&limit=5" \
  -H "accept: application/json"

# 응답:
{
  "assets": [
    {
      "price_feed_id": "c5e0e0c92116c0c070a242b254270441a6201af680a33e0381561c59db3266c9",
      "symbol": "BTC/USDT",
      "base": "BTC",
      "quote_currency": "USDT",
      "asset_type": "crypto",
      "description": "Bitcoin / Tether USD",
      "display_symbol": "BTC/USDT"
    }
  ],
  "count": 1
}
```

### 자산 추가

```bash
curl -X POST "http://localhost:8080/api/users/123/portfolio/assets" \
  -H "Content-Type: application/json" \
  -d '{
    "asset_id": "c5e0e0c92116c0c070a242b254270441a6201af680a33e0381561c59db3266c9",
    "quantity": "0.5",
    "average_price": "45000"
  }'
```

## 🎯 향후 작업 계획 (우선순위별)

### 🔴 High Priority - Core Infrastructure

#### 1. 데이터베이스 연동 (PostgreSQL) ✅ **완료**

- [x] **사용자 테이블 구현**
  ```sql
  CREATE TABLE users (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    email VARCHAR UNIQUE NOT NULL,
    password_hash VARCHAR NOT NULL,
    subscription_tier VARCHAR NOT NULL DEFAULT 'free',
    created_at TIMESTAMP DEFAULT NOW(),
    updated_at TIMESTAMP DEFAULT NOW()
  );
  ```
- [x] **포트폴리오 테이블 구현**
  ```sql
  CREATE TABLE portfolio_assets (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id UUID REFERENCES users(id) ON DELETE CASCADE,
    asset_type_id INTEGER,
    name VARCHAR NOT NULL,
    ticker VARCHAR NOT NULL,
    quantity DECIMAL(20,8) NOT NULL CHECK (quantity > 0),
    average_price DECIMAL(20,8) NOT NULL CHECK (average_price > 0),
    pyth_feed_id VARCHAR,
    created_at TIMESTAMP DEFAULT NOW(),
    updated_at TIMESTAMP DEFAULT NOW()
  );
  ```
- [x] **Repository 패턴 구현**
  - `UserRepository`: 사용자 CRUD 작업
  - `AssetRepository`: 포트폴리오 자산 관리
  - 실제 데이터베이스 쿼리로 Mock 데이터 완전 제거
- [x] **데이터베이스 마이그레이션 시스템**
  - SQLx migrations 통합
  - 자동 스키마 생성 및 관리

#### 2. 사용자 인증 시스템 ✅ **완료**

- [x] **JWT 토큰 기반 인증**
  - 회원가입/로그인 엔드포인트 (`/auth/register`, `/auth/login`)
  - 토큰 생성/검증 미들웨어 (`JwtService`, `AuthenticatedUser`)
  - 패스워드 해싱 (bcrypt)
  - 토큰 갱신 및 로그아웃 지원
- [x] **권한 관리**
  - 사용자별 포트폴리오 접근 제한
  - JWT 미들웨어로 API 요청 자동 인증 확인
  - 보호된 엔드포인트와 공개 엔드포인트 분리

### 🟡 Medium Priority - Enhanced Features

#### 3. 고급 포트폴리오 기능

- [ ] **트랜잭션 관리**
  - 매수/매도 기록
  - 평균 단가 자동 계산 (FIFO/LIFO)
  - 수수료 계산
- [ ] **포트폴리오 분석**
  - 자산별 비중 분석
  - 위험도 평가
  - 다각화 지수
- [ ] **알림 시스템**
  - 가격 알림 (목표가 도달시)
  - 포트폴리오 손익 알림
  - 뉴스/이벤트 알림

#### 4. 성능 최적화

- [ ] **캐싱 시스템**
  - Redis 통합
  - 가격 데이터 캐싱 (5분 간격)
  - 포트폴리오 계산 결과 캐싱
- [ ] **배치 처리**
  - 대량 가격 업데이트 최적화
  - 백그라운드 작업 스케줄링

### 🟢 Low Priority - Advanced Features

#### 5. 추가 데이터 소스 통합

- [ ] **다중 가격 소스**
  - CoinGecko API 통합
  - Alpha Vantage (주식 데이터)
  - 가격 검증 및 평균화
- [ ] **DeFi 프로토콜 통합**
  - Uniswap 가격 피드
  - Compound/Aave 수익률 데이터

#### 6. 고급 분석 도구

- [ ] **백테스팅 엔진**
  - 과거 데이터 기반 전략 테스트
  - 수익률 시뮬레이션
- [ ] **AI/ML 기능**
  - 가격 예측 모델
  - 포트폴리오 최적화 추천

## 🛠️ 기술 스택 상세

### Backend Core

- **Rust 1.75+** - 메모리 안전성 + 제로코스트 추상화
- **Axum 0.7** - 현대적 웹 프레임워크
- **Tokio** - 비동기 런타임
- **SQLx** - 타입 안전 SQL (PostgreSQL)
- **Serde** - 직렬화/역직렬화

### External APIs

- **Pyth Network** - 실시간 가격 데이터
- **Hermes API** - Pyth 가격 피드 엔드포인트

### Data & Storage

- **PostgreSQL 15+** - 주 데이터베이스
- **Redis** - 캐싱 및 세션 관리 (향후)

### Monitoring & Ops

- **Tracing** - 구조화된 로깅
- **CORS** - iOS 앱 통신 지원

## 📈 개발 일지

### Phase 1: 기본 아키텍처 (완료)

- **2025-07-29**: 프로젝트 구조 설계 및 Axum 서버 구축
- **2025-07-29**: Pyth Network API 통합 및 가격 데이터 파싱
- **2025-07-30**: 동적 Feed ID 선택 시스템 구현
- **2025-07-30**: 실시간 포트폴리오 계산 엔진 완성

### Phase 1.5: iOS 통합 (완료)

- **2025-07-30**: iOS SwiftUI 앱과 API 연동
- **2025-07-30**: CORS 설정 및 실시간 데이터 스트리밍
- **2025-07-30**: 가격 파싱 정확성 개선 (expo 처리 수정)

### Phase 2: 데이터베이스 연동 (완료) ✅

- **2025-07-30**: PostgreSQL 스키마 설계 및 마이그레이션 완료
- **2025-07-30**: SQLx 통합 및 실제 데이터 CRUD 구현
- **2025-07-30**: Repository 패턴으로 Mock 데이터 완전 제거
- **2025-07-30**: 컴파일 오류 수정 및 데이터베이스 연동 검증

### Phase 3: 인증 및 보안 (완료) ✅

- **2025-07-31**: JWT 토큰 시스템 구축 완료
- **2025-07-31**: 사용자 관리 및 권한 제어 구현
- **2025-07-31**: iOS 앱과 완전 연동 및 foreign key 문제 해결

### Phase 4: 고급 기능 (준비 중)

- **예정**: 트랜잭션 관리 시스템
- **예정**: 포트폴리오 분석 도구  
- **예정**: 알림 및 캐싱 시스템

## 🚀 배포 및 운영

### 로컬 개발

```bash
# 서버 실행
cargo run

# 빌드 확인
cargo check

# 테스트 실행
cargo test
```

### 프로덕션 준비사항

- [ ] Docker 컨테이너화
- [ ] CI/CD 파이프라인 (GitHub Actions)
- [ ] 환경 변수 관리 (.env)
- [ ] 로그 레벨 설정
- [ ] 모니터링 대시보드

## 📞 API 문서

전체 API 문서는 서버 실행 후 다음 엔드포인트에서 확인:

- **서버 정보**: `GET http://localhost:8080/`
- **헬스체크**: `GET http://localhost:8080/health`

---

**마지막 업데이트**: 2025-07-31  
**현재 상태**: Phase 3 완료 (JWT 인증 시스템), Phase 4 준비 중  
**다음 마일스톤**: 고급 포트폴리오 기능 (트랜잭션 관리, 분석 도구)
