# CAPI Backend 🚀

실시간 포트폴리오 추적을 위한 고성능 Rust 백엔드 서버

## 🎯 주요 기능

- **실시간 가격 데이터**: Pyth Network 통합으로 600+ 자산의 실시간 가격 제공
- **포트폴리오 관리**: 사용자별 자산 추가/수정/삭제 및 실시간 수익률 계산
- **동적 Feed ID 선택**: 암호화폐는 USDT 페어, 주식은 USD 페어 자동 선택
- **고성능 아키텍처**: Rust + Axum으로 제로코스트 추상화 구현
- **PostgreSQL 연동**: Repository 패턴으로 안전한 데이터 관리

## 🐳 Docker로 빠른 시작 (추천)

### 전체 시스템 실행
```bash
# 간편 실행 스크립트 사용
./docker-start.sh

# 또는 직접 실행
docker-compose up --build
```

### 개별 명령어
```bash
# 백그라운드 실행
docker-compose up -d

# 로그 확인
docker-compose logs -f

# 서비스 재시작
docker-compose restart

# 정리
docker-compose down
```

## 🛠️ 로컬 개발 (Docker 없이)

### 사전 요구사항
- Rust 1.75+
- PostgreSQL 15+
- sqlx-cli

### 설정
```bash
# 1. PostgreSQL 데이터베이스 생성
createdb capi_db

# 2. 환경 변수 설정
cp .env.example .env
# DATABASE_URL을 로컬 PostgreSQL로 변경

# 3. 마이그레이션 실행
cargo install sqlx-cli
sqlx migrate run

# 4. 서버 실행
cargo run
```

## 📊 API 엔드포인트

### 포트폴리오 관리
- `GET /api/portfolio` - 현재 사용자 포트폴리오
- `GET /api/portfolio/demo` - 데모 포트폴리오 (실시간 가격)
- `POST /api/users/{user_id}/portfolio/assets` - 자산 추가
- `PUT /api/users/{user_id}/portfolio/assets/{asset_id}` - 자산 수정
- `DELETE /api/users/{user_id}/portfolio/assets/{asset_id}` - 자산 삭제

### 자산 검색 및 가격
- `GET /api/assets/search?query={ticker}&limit={limit}` - 자산 검색
- `GET /api/prices?tickers={BTC,ETH}` - 실시간 가격 조회
- `GET /api/prices/feeds?feed_ids={id1,id2}` - Feed ID별 가격

### 시스템
- `GET /health` - 서버 상태 확인
- `GET /` - API 정보

## 🧪 API 테스트

### 기본 테스트
```bash
# 서버 상태 확인
curl http://localhost:8080/health

# 데모 포트폴리오 (실시간 가격)
curl http://localhost:8080/api/portfolio/demo

# 자산 검색
curl "http://localhost:8080/api/assets/search?query=bitcoin&limit=5"
```

### 포트폴리오 관리 테스트
```bash
# 현재 사용자 포트폴리오
curl http://localhost:8080/api/portfolio

# 자산 추가
curl -X POST http://localhost:8080/api/users/123/portfolio/assets \
  -H "Content-Type: application/json" \
  -d '{
    "ticker": "BTC",
    "name": "Bitcoin", 
    "quantity": "0.5",
    "average_price": "45000"
  }'
```

## 🏗️ 아키텍처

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
                       │    (Docker)     │
                       │ - User Data     │
                       │ - Portfolio     │
                       │ - Transactions  │
                       └─────────────────┘
```

## 🗄️ 데이터베이스 스키마

### 사용자 테이블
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

### 포트폴리오 자산 테이블
```sql
CREATE TABLE portfolio_assets (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id UUID REFERENCES users(id) ON DELETE CASCADE,
    name VARCHAR NOT NULL,
    ticker VARCHAR NOT NULL,
    quantity DECIMAL(20,8) NOT NULL CHECK (quantity > 0),
    average_price DECIMAL(20,8) NOT NULL CHECK (average_price > 0),
    pyth_feed_id VARCHAR, -- 자동 조회된 Pyth Feed ID
    created_at TIMESTAMP DEFAULT NOW(),
    updated_at TIMESTAMP DEFAULT NOW()
);
```

## 🔧 기술 스택

- **언어**: Rust 1.75+
- **웹 프레임워크**: Axum 0.7
- **데이터베이스**: PostgreSQL 15 + SQLx
- **실시간 데이터**: Pyth Network Hermes API
- **컨테이너**: Docker + Docker Compose
- **JSON 처리**: Serde
- **로깅**: Tracing

## 📈 성능 특징

- **제로코스트 추상화**: Rust의 메모리 안전성과 성능을 동시에
- **실시간 가격 업데이트**: Pyth Network의 고빈도 가격 피드
- **동적 Feed 선택**: 최적의 가격 피드 자동 선택 (USDT/USD 페어)
- **Repository 패턴**: 데이터 액세스 계층 추상화
- **Connection Pooling**: SQLx 커넥션 풀로 데이터베이스 최적화

## 🚀 배포

### Docker를 사용한 프로덕션 배포
```bash
# 프로덕션 빌드
docker-compose -f docker-compose.yml -f docker-compose.prod.yml up --build -d

# 또는 개별 이미지 빌드
docker build -t capi-backend .
docker run -d -p 8080:8080 --env-file .env capi-backend
```

### 환경 변수
```bash
# 필수 환경 변수
DATABASE_URL=postgresql://user:password@host:5432/dbname
PYTH_HERMES_URL=https://hermes.pyth.network
JWT_SECRET=your-secret-key-here

# 선택적 환경 변수
HOST=0.0.0.0
PORT=8080
RUST_LOG=info
MAX_CONNECTIONS=10
```

## 📝 개발 상태

- ✅ **Phase 1**: 기본 아키텍처 및 Pyth Network 통합
- ✅ **Phase 2**: PostgreSQL 연동 및 Repository 패턴
- ✅ **Phase 3**: Docker 환경 구성
- 🔄 **Phase 4**: JWT 인증 시스템 (진행 예정)
- 📋 **Phase 5**: 고급 포트폴리오 기능 (계획)

## 🤝 기여하기

1. 이 저장소를 포크합니다
2. 기능 브랜치를 생성합니다 (`git checkout -b feature/amazing-feature`)
3. 변경사항을 커밋합니다 (`git commit -m 'Add some amazing feature'`)
4. 브랜치에 푸시합니다 (`git push origin feature/amazing-feature`)  
5. Pull Request를 생성합니다

## 📄 라이선스

이 프로젝트는 MIT 라이선스 하에 있습니다.

---

**마지막 업데이트**: 2025-07-30  
**버전**: 0.1.0  
**상태**: 활발한 개발 중 🔥