# 🚀 CAPI Backend 배포 가이드

## 🛠️ 개발 환경 설정

### **사전 요구사항**
```bash
# Rust 설치
curl --proto '=https' --tlsv1.2 -sSf https://sh.rustup.rs | sh
rustup update

# PostgreSQL 설치 (macOS)
brew install postgresql
brew services start postgresql

# 또는 Docker 사용
docker run --name postgres -e POSTGRES_PASSWORD=password -p 5432:5432 -d postgres:15
```

### **데이터베이스 설정**
```bash
# 데이터베이스 생성
createdb capi_db

# 환경 변수 설정
cp .env.example .env

# .env 파일 편집
DATABASE_URL=postgresql://username:password@localhost/capi_db
JWT_SECRET=your-super-secret-jwt-key-here
PYTH_HERMES_URL=https://hermes.pyth.network
RUST_LOG=info
```

### **개발 도구 설치**
```bash
# SQLx CLI (데이터베이스 마이그레이션)
cargo install sqlx-cli --no-default-features --features rustls,postgres

# 개발용 자동 재시작
cargo install cargo-watch

# 성능 분석 도구
cargo install cargo-flamegraph
```

---

## 🏃‍♂️ 로컬 개발 실행

### **1단계: 의존성 설치**
```bash
cd capi-backend
cargo build
```

### **2단계: 데이터베이스 마이그레이션**
```bash
# 마이그레이션 실행
sqlx migrate run

# 마이그레이션 상태 확인
sqlx migrate info
```

### **3단계: 개발 서버 시작**
```bash
# 자동 재시작으로 개발 서버 실행
cargo watch -x "run"

# 또는 일반 실행
cargo run
```

### **4단계: API 테스트**
```bash
# 헬스 체크
curl http://localhost:8080/health

# 실시간 가격 조회
curl "http://localhost:8080/api/prices?tickers=BTC,ETH"

# 데모 포트폴리오
curl http://localhost:8080/api/portfolio/demo
```

---

## 🧪 테스트 실행

### **단위 테스트**
```bash
# 모든 테스트 실행
cargo test

# 특정 모듈 테스트
cargo test services::pyth_service

# 테스트 출력과 함께 실행
cargo test -- --nocapture
```

### **통합 테스트**
```bash
# 통합 테스트 실행 (DB 필요)
DATABASE_URL=postgresql://test:test@localhost/capi_test cargo test --test integration
```

### **성능 벤치마크**
```bash
# 벤치마크 실행
cargo bench

# 성능 프로파일링
cargo flamegraph --bin capi-backend
```

---

## 🐳 Docker 배포

### **Dockerfile**
```dockerfile
# Multi-stage build for optimal size
FROM rust:1.75 as builder

WORKDIR /app
COPY . .
RUN cargo build --release

FROM debian:bookworm-slim

# Install runtime dependencies
RUN apt-get update && apt-get install -y \
    ca-certificates \
    && rm -rf /var/lib/apt/lists/*

WORKDIR /app
COPY --from=builder /app/target/release/capi-backend .

EXPOSE 8080
CMD ["./capi-backend"]
```

### **docker-compose.yml**
```yaml
version: '3.8'

services:
  app:
    build: .
    ports:
      - "8080:8080"
    environment:
      - DATABASE_URL=postgresql://postgres:password@db:5432/capi_db
      - JWT_SECRET=production-jwt-secret
      - PYTH_HERMES_URL=https://hermes.pyth.network
      - RUST_LOG=info
    depends_on:
      - db

  db:
    image: postgres:15
    environment:
      - POSTGRES_DB=capi_db
      - POSTGRES_USER=postgres
      - POSTGRES_PASSWORD=password
    volumes:
      - postgres_data:/var/lib/postgresql/data
    ports:
      - "5432:5432"

volumes:
  postgres_data:
```

### **Docker 명령어**
```bash
# 이미지 빌드
docker build -t capi-backend .

# 컨테이너 실행
docker run -p 8080:8080 capi-backend

# Docker Compose로 전체 스택 실행
docker-compose up -d

# 로그 확인
docker-compose logs -f app
```

---

## ☁️ 클라우드 배포

### **AWS ECS 배포**
```bash
# ECR에 이미지 푸시
aws ecr get-login-password --region us-east-1 | docker login --username AWS --password-stdin <account-id>.dkr.ecr.us-east-1.amazonaws.com

docker tag capi-backend:latest <account-id>.dkr.ecr.us-east-1.amazonaws.com/capi-backend:latest
docker push <account-id>.dkr.ecr.us-east-1.amazonaws.com/capi-backend:latest
```

### **Railway 배포**
```bash
# Railway CLI 설치
npm install -g @railway/cli

# 프로젝트 연결
railway login
railway link

# 환경 변수 설정
railway variables set DATABASE_URL=<postgres-url>
railway variables set JWT_SECRET=<secret>

# 배포
railway up
```

### **Fly.io 배포**
```toml
# fly.toml
app = "capi-backend"
primary_region = "nrt"

[build]

[http_service]
  internal_port = 8080
  force_https = true
  auto_stop_machines = true
  auto_start_machines = true

[[vm]]
  memory = "1gb"
  cpu_kind = "shared"
  cpus = 1

[env]
  RUST_LOG = "info"
```

```bash
# Fly.io 배포
fly deploy

# 환경 변수 설정
fly secrets set JWT_SECRET=<secret>
fly secrets set DATABASE_URL=<postgres-url>
```

---

## 🔧 환경 변수 설정

### **필수 환경 변수**
```bash
# 데이터베이스
DATABASE_URL=postgresql://user:password@host:port/database

# JWT 인증
JWT_SECRET=super-secret-key-at-least-32-chars

# Pyth Network
PYTH_HERMES_URL=https://hermes.pyth.network

# 서버 설정
HOST=0.0.0.0
PORT=8080

# 로깅
RUST_LOG=info

# 성능 설정
MAX_CONNECTIONS=100
CONNECTION_TIMEOUT=30
POOL_TIMEOUT=30
```

### **선택적 환경 변수**
```bash
# Rate Limiting
RATE_LIMIT_REQUESTS=1000
RATE_LIMIT_WINDOW=60

# 모니터링
SENTRY_DSN=https://sentry.io/...
JAEGER_ENDPOINT=http://jaeger:14268/api/traces
```

---

## 📊 모니터링 및 로깅

### **구조화된 로깅**
```rust
// 로그 레벨 설정
RUST_LOG=capi_backend=info,sqlx=warn,reqwest=warn

// 로그 포맷 (JSON for production)
RUST_LOG_FORMAT=json
```

### **메트릭스 수집**
```bash
# Prometheus 메트릭스 엔드포인트
curl http://localhost:8080/metrics
```

### **헬스 체크**
```bash
# 기본 헬스 체크
curl http://localhost:8080/health

# 상세 헬스 체크 (내부 서비스 상태 포함)
curl http://localhost:8080/health/detailed
```

---

## 🛡️ 보안 설정

### **HTTPS 설정**
```bash
# Let's Encrypt 인증서 (Nginx 프록시 사용)
server {
    listen 443 ssl;
    server_name api.capi.app;
    
    ssl_certificate /etc/letsencrypt/live/api.capi.app/fullchain.pem;
    ssl_certificate_key /etc/letsencrypt/live/api.capi.app/privkey.pem;
    
    location / {
        proxy_pass http://localhost:8080;
        proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
        proxy_set_header X-Forwarded-Proto $scheme;
    }
}
```

### **방화벽 설정**
```bash
# 필요한 포트만 열기
ufw allow 22    # SSH
ufw allow 80    # HTTP
ufw allow 443   # HTTPS
ufw enable
```

### **JWT 보안**
```bash
# 강력한 JWT 시크릿 생성 (32+ characters)
openssl rand -base64 32

# 토큰 만료 시간 설정 (24시간)
JWT_EXPIRATION=86400
```

---

## 🔄 CI/CD 파이프라인

### **GitHub Actions**
```yaml
# .github/workflows/deploy.yml
name: Deploy to Production

on:
  push:
    branches: [main]

jobs:
  test:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v3
      - uses: actions-rs/toolchain@v1
        with:
          toolchain: stable
      - run: cargo test

  deploy:
    needs: test
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v3
      - name: Deploy to Railway
        run: |
          npm install -g @railway/cli
          railway deploy
        env:
          RAILWAY_TOKEN: ${{ secrets.RAILWAY_TOKEN }}
```

---

## 📈 성능 최적화

### **컴파일 최적화**
```toml
# Cargo.toml
[profile.release]
opt-level = 3
lto = true
codegen-units = 1
panic = "abort"
strip = true
```

### **런타임 최적화**
```bash
# Jemalloc 메모리 할당자 사용
export MALLOC_CONF="background_thread:true,metadata_thp:auto"

# 워커 스레드 수 설정
export TOKIO_WORKER_THREADS=4
```

### **데이터베이스 최적화**
```sql
-- 연결 풀 설정
ALTER SYSTEM SET max_connections = 200;
ALTER SYSTEM SET shared_buffers = '256MB';
ALTER SYSTEM SET effective_cache_size = '1GB';
```

---

## 🚨 문제 해결

### **일반적인 오류**

**Database connection failed**
```bash
# PostgreSQL 서비스 상태 확인
brew services list | grep postgresql

# 연결 테스트
psql $DATABASE_URL -c "SELECT 1;"
```

**Pyth API errors**
```bash
# Hermes 서비스 상태 확인
curl -I https://hermes.pyth.network/health

# Rate limit 상태 확인
curl -H "X-Forwarded-For: YOUR_IP" https://hermes.pyth.network/api/latest_vaas
```

**JWT token errors**
```bash
# 토큰 디코딩 및 검증
echo "JWT_TOKEN" | jwt decode

# 시크릿 키 확인
echo $JWT_SECRET | wc -c  # 32+ characters 필요
```

### **로그 분석**
```bash
# 에러 로그 필터링
docker logs capi-backend 2>&1 | grep ERROR

# 성능 로그 분석
docker logs capi-backend 2>&1 | grep "response_time"
```

---

## 📚 추가 리소스

- **Rust Performance Guide**: https://nnethercote.github.io/perf-book/
- **Axum Documentation**: https://docs.rs/axum/
- **SQLx Guide**: https://docs.rs/sqlx/
- **PostgreSQL Tuning**: https://pgtune.leopard.in.ua/

---

**마지막 업데이트**: 2025-07-29  
**환경**: Development → Production Ready 🚀