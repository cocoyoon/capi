# 🚀 Zero-Cost Rust Backend Implementation Plan

## 📋 프로젝트 개요

- **백엔드 스택**: Rust + PostgreSQL + Axum
- **핵심 철학**: Zero-Cost Abstractions
- **API 유형**: RESTful API  
- **실시간 데이터**: Pyth Network Integration
- **인증**: JWT Bearer Token (Phase 2)

---

## 🎯 구현 우선순위 (실시간 가격 우선)

### **Phase 1: Real-time Price Service (Week 1)**
- [x] 프로젝트 구조 및 zero-cost 의존성 설정
- [x] Pyth Network service 구현
- [x] Database 연결 및 기본 모델
- [ ] 실시간 가격 조회 API 핸들러
- [ ] 데모 포트폴리오 엔드포인트
- [ ] iOS 앱 연동 테스트
- [ ] 에러 처리 및 fallback 로직

### **Phase 2: Authentication System (Week 2-3)**
- [ ] JWT 토큰 생성/검증 구현
- [ ] 사용자 모델 및 인증 API
- [ ] 인증 미들웨어
- [ ] Protected endpoints 구현

### **Phase 3: Portfolio Management (Week 4-5)**
- [ ] 사용자별 자산 CRUD API
- [ ] 포트폴리오 계산 로직
- [ ] 자산 추가 시 price feed 검증

### **Phase 4: History & Charts (Week 6-7)**
- [ ] 일일 가격 수집 백그라운드 서비스
- [ ] 히스토리 데이터 스토리지
- [ ] 차트 데이터 API
- [ ] 포트폴리오 성과 분석

### **Phase 5: Production Ready (Week 8)**
- [ ] 성능 최적화
- [ ] 모니터링 및 로깅
- [ ] 배포 자동화
- [ ] 문서화 완성

---

## 🏗️ 시스템 아키텍처

### **Core Components**
```
┌─────────────────┐    ┌─────────────────┐    ┌─────────────────┐
│   iOS App       │────│  Rust Backend   │────│  PostgreSQL     │
│                 │    │  (Axum)         │    │  Database       │
└─────────────────┘    └─────────────────┘    └─────────────────┘
                              │
                       ┌─────────────────┐
                       │ Pyth Network    │
                       │ (Price Feeds)   │  
                       └─────────────────┘
```

### **Zero-Cost Design Principles**
- **Static Dispatch**: 트레이트 + 제네릭으로 런타임 오버헤드 제거
- **Compile-time Optimization**: const 함수, 인라인 최적화
- **Memory Efficiency**: SmallVec, 객체 풀링, 문자열 인터닝
- **Type Safety**: Phantom types로 컴파일 타임 상태 관리

---

## 📊 데이터베이스 스키마

### **Users (Phase 2)**
```sql
CREATE TABLE users (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    email VARCHAR(255) UNIQUE NOT NULL,
    password_hash VARCHAR(255) NOT NULL,
    subscription_tier VARCHAR(20) DEFAULT 'free',
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);
```

### **Portfolio Assets**
```sql
CREATE TABLE portfolio_assets (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id UUID NOT NULL REFERENCES users(id),
    ticker VARCHAR(20) NOT NULL,
    name VARCHAR(255) NOT NULL,
    quantity DECIMAL(20, 8) NOT NULL,
    average_price DECIMAL(20, 8) NOT NULL,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);
```

### **Daily Price History**
```sql
CREATE TABLE daily_price_history (
    id SERIAL PRIMARY KEY,
    ticker VARCHAR(20) NOT NULL,
    date DATE NOT NULL,
    closing_price DECIMAL(20, 8) NOT NULL,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    UNIQUE(ticker, date)
);
```

---

## 🌐 API 엔드포인트 설계

### **Phase 1: Real-time Prices (공개)**
```rust
GET /api/prices?tickers=BTC,ETH,AAPL
GET /api/portfolio/demo
GET /health
```

### **Phase 2: Authentication**
```rust
POST /auth/register
POST /auth/login
GET /auth/me
```

### **Phase 3: Portfolio Management (인증 필요)**
```rust
GET /portfolio
POST /portfolio/assets
PUT /portfolio/assets/{id}
DELETE /portfolio/assets/{id}
```

### **Phase 4: History & Charts**
```rust
GET /portfolio/history?period=1w
GET /assets/{ticker}/history?period=1m
```

---

## ⚡ 성능 목표

- **API 응답 시간**: < 200ms (95th percentile)
- **메모리 사용량**: < 100MB (baseline)
- **동시 사용자**: 1000+ concurrent
- **API 호출 효율성**: 사용자당 < 5 Pyth calls/day
- **데이터베이스 쿼리**: < 50ms 평균

---

## 🔧 개발 환경 설정

### **필수 도구**
```bash
# Rust 툴체인
rustup update
cargo install cargo-watch
cargo install sqlx-cli

# PostgreSQL
brew install postgresql
createdb capi_db

# 환경 변수
cp .env.example .env
# DATABASE_URL, JWT_SECRET 등 설정
```

### **개발 명령어**
```bash
# 개발 서버 실행
cargo watch -x "run"

# 데이터베이스 마이그레이션
sqlx migrate run

# 테스트 실행
cargo test

# 성능 벤치마크
cargo bench
```

---

## 📱 iOS 연동 가이드

### **네트워크 계층 수정**
```swift
// APIService.swift에서 base URL 수정
private let baseURL = "http://localhost:8080"

// 새로운 엔드포인트 추가
func getRealtimePrices(tickers: [String]) async throws -> PriceResponse
func getDemoPortfolio() async throws -> Portfolio
```

### **모델 동기화**
```swift
// Rust Decimal -> Swift Double 변환
// DateTime ISO 8601 포맷 처리
// 에러 응답 구조 통일
```

---

## 🚨 중요 고려사항

### **보안**
- JWT 토큰 만료 시간: 24시간
- bcrypt cost factor: 12
- CORS 설정 필수
- Rate limiting 구현

### **확장성**
- Connection pooling 최적화
- Redis 캐싱 (필요시)
- Background job 처리
- 수평 확장 고려

### **모니터링**
- 구조화된 로깅 (tracing)
- Prometheus metrics
- Health check 엔드포인트
- Error reporting

---

## 📚 참고 자료

- [Pyth Network Documentation](https://docs.pyth.network/)
- [Axum Web Framework](https://docs.rs/axum/)
- [SQLx Database Toolkit](https://docs.rs/sqlx/)
- [Rust Performance Book](https://nnethercote.github.io/perf-book/)

---

**마지막 업데이트**: 2025-07-29  
**상태**: Phase 1 진행 중 🚧