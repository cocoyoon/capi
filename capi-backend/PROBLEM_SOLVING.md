# CAPI Backend 문제 해결 기록

## 2025-07-30 Docker 환경 구축 및 마이그레이션 문제 해결

### 발생 문제들과 해결 과정

| 시간 | 문제 | 원인 분석 | 해결 방법 | 결과 |
|------|------|-----------|-----------|------|
| 16:06 | `migration 1 was previously applied but has been modified` | SQLx 마이그레이션 체크섬 불일치 | 볼륨 삭제 시도 (`docker-compose down -v`) | ❌ 문제 지속 |
| 16:08 | 동일한 마이그레이션 오류 반복 | Docker 볼륨이 완전히 삭제되지 않음 | PostgreSQL 스키마 완전 초기화 (`DROP SCHEMA public CASCADE`) | ❌ 마이그레이션 기록 지속 |
| 16:10 | users 테이블 중복 생성 오류 | 첫 마이그레이션은 성공했으나 재시작 시 체크섬 불일치 | 중복 마이그레이션 파일 발견 및 정리 | ✅ 파일 정리 완료 |
| 16:24 | `edition2024` feature required | Cargo.lock이 Docker Rust 버전보다 최신 | Dockerfile에서 `rust:1.75` → `rustlang/rust:nightly-slim` 변경 | ✅ 빌드 성공 |
| 16:30 | 마이그레이션 체크섬 지속적 불일치 | 로컬 환경과 Docker 환경의 Cargo 버전 차이로 생성된 Cargo.lock | 새로운 Cargo.lock 생성 및 Docker nightly 사용 | ✅ 컴파일 문제 해결 |
| 16:35 | 마이그레이션 버전 불일치 반복 | `001_initial.sql`과 `001_create_users.sql` 파일명 충돌 | 중복 마이그레이션 파일 삭제 | ❌ 체크섬 문제 지속 |
| 16:38 | 마이그레이션 적용 후 재시작 시 실패 | SQLx가 파일 체크섬을 다르게 계산 | 마이그레이션 기록 직접 수정 시도 | ❌ 체크섬 계산 방식 차이 |
| 16:39 | "users already exists" 오류 | 마이그레이션 기록 삭제 후 테이블은 남아있음 | 마이그레이션 파일을 `IF NOT EXISTS` 구문으로 수정 | ✅ 중복 생성 방지 |
| 16:41 | Docker 이미지가 이전 파일 사용 | Docker 이미지 캐시에 이전 마이그레이션 파일 포함 | `docker-compose up --build` 실행 | ✅ 최종 해결 |
| 17:45 | 수정된 마이그레이션 파일로 재빌드 시 체크섬 오류 재발 | SQLx가 한번 적용된 마이그레이션 파일의 수정을 감지 | 새로운 마이그레이션 파일 `002_fix_schema.sql` 생성 | ✅ 새 마이그레이션으로 해결 |

### 핵심 문제와 해결책

#### 1. Rust 버전 호환성 문제
- **문제**: 로컬 환경의 nightly Rust와 Docker의 stable Rust 간 Cargo.lock 버전 불일치
- **해결**: Docker에서도 nightly 버전 사용 (`rustlang/rust:nightly-slim`)

#### 2. SQLx 마이그레이션 체크섬 문제  
- **문제**: 마이그레이션 파일 수정 후 체크섬 불일치로 재적용 불가
- **근본 원인**: 
  - 중복된 마이그레이션 파일 (`001_initial.sql`, `001_create_users.sql`)
  - 마이그레이션 적용 중 파일 수정으로 인한 체크섬 변경
- **해결**: 
  1. 중복 파일 제거
  2. 마이그레이션 파일을 `IF NOT EXISTS` 구문으로 안전하게 수정
  3. Docker 이미지 재빌드로 최신 파일 적용

#### 3. Docker 캐시 문제
- **문제**: 파일 수정 후에도 Docker가 이전 버전 사용
- **해결**: `--build` 플래그로 이미지 강제 재빌드

### 최종 해결된 구성

```sql
-- migrations/001_initial.sql
CREATE TABLE IF NOT EXISTS users (...);
CREATE TABLE IF NOT EXISTS assets (...);
-- 모든 테이블과 인덱스를 IF NOT EXISTS로 안전하게 생성
```

```dockerfile
# Dockerfile
FROM rustlang/rust:nightly-slim as builder
# nightly 버전으로 edition2024 지원
```

### 교훈

1. **마이그레이션 파일 관리**: 중복 버전 번호 사용 금지
2. **환경 일관성**: 로컬과 Docker 환경의 Rust 버전 통일 필요  
3. **안전한 스키마 변경**: `IF NOT EXISTS` 구문으로 중복 생성 방지
4. **Docker 캐시 주의**: 파일 변경 시 반드시 재빌드 확인
5. **마이그레이션 수정 금지**: 한번 적용된 마이그레이션 파일은 절대 수정하지 말고 새로운 파일 생성

### 다음 단계

- [x] Docker 환경 정상 구동 확인
- [x] API 엔드포인트 안정성 테스트
- [x] iOS 앱과 백엔드 연동 테스트
- [ ] 프로덕션 배포 준비

---

## 2025-07-31 JWT 인증 시스템 구현 및 Foreign Key 제약 문제 해결

### 발생 문제들과 해결 과정

| 시간 | 문제 | 원인 분석 | 해결 방법 | 결과 |
|------|------|-----------|-----------|------|
| 05:30 | `subscription_tier` 컬럼 없음 오류 | 새 컬럼이 마이그레이션에 누락 | `004_add_subscription_tier.sql` 마이그레이션 추가 | ✅ 회원가입/로그인 성공 |
| 05:35 | Foreign key constraint 위반 오류 | iOS 앱에서 하드코딩된 테스트 사용자 ID 사용 | 실제 인증된 사용자 ID 사용하도록 수정 | ✅ 포트폴리오 자산 추가 성공 |
| 05:40 | 포트폴리오 조회 시 테스트 사용자 ID 조회 | 백엔드 핸들러에서 하드코딩된 사용자 ID 사용 | JWT 미들웨어로 실제 사용자 ID 추출 | ✅ 인증된 사용자 포트폴리오 조회 |

### 핵심 문제와 해결책

#### 1. 데이터베이스 스키마 누락
- **문제**: 인증 시스템에 필요한 `subscription_tier` 컬럼이 users 테이블에 없음
- **해결**: 새 마이그레이션 파일로 컬럼 추가
  ```sql
  ALTER TABLE users 
  ADD COLUMN subscription_tier VARCHAR(20) NOT NULL DEFAULT 'free' 
  CHECK (subscription_tier IN ('free', 'pro'));
  ```

#### 2. iOS 앱의 하드코딩된 사용자 ID 문제
- **문제**: `AddAssetFromSearchView`에서 `"123e4567-e89b-12d3-a456-426614174000"` 테스트 ID 사용
- **근본 원인**: 실제 인증된 사용자 정보 연동 부족
- **해결**: 
  1. `AuthenticationService` 환경 객체 주입
  2. 실제 사용자 ID 추출 로직 구현
  3. 새로운 간단한 API 엔드포인트 생성 (`/api/portfolio/assets`)

#### 3. 백엔드 핸들러의 하드코딩된 사용자 ID
- **문제**: `get_current_user_portfolio()`에서 테스트 사용자 ID 하드코딩
- **해결**: JWT 미들웨어 `AuthenticatedUser` 파라미터로 실제 사용자 추출

### 구현된 JWT 인증 시스템

#### JWT 유틸리티 (`src/utils/jwt.rs`)
```rust
impl JwtService {
    pub fn generate_token(user: &User) -> Result<String>
    pub fn validate_token(token: &str) -> Result<Claims>
    pub fn extract_token_from_header(auth_header: &str) -> Result<&str>
}

impl AuthenticatedUser {
    // Axum 미들웨어로 자동 JWT 검증
    async fn from_request_parts(parts: &mut Parts, _state: &S) -> Result<Self>
}
```

#### 인증 핸들러 (`src/handlers/auth.rs`)
```rust
pub async fn register(Json(request): Json<CreateUserRequest>) -> Result<impl IntoResponse>
pub async fn login(Json(request): Json<LoginRequest>) -> Result<impl IntoResponse>
pub async fn get_current_user(authenticated_user: AuthenticatedUser) -> Result<impl IntoResponse>
```

#### 보호된 포트폴리오 엔드포인트
```rust
pub async fn get_current_user_portfolio(
    authenticated_user: AuthenticatedUser,
    Query(query): Query<PortfolioQuery>
) -> Result<Json<UserPortfolioResponse>>

pub async fn add_asset_to_current_user_portfolio(
    authenticated_user: AuthenticatedUser,
    Json(request): Json<AddAssetRequest>
) -> Result<Json<serde_json::Value>>
```

### iOS 앱 통합 완료

#### APIService 수정
- 인증 엔드포인트용 URL 분리 (`/auth` vs `/api`)
- `addAssetToCurrentUserPortfolio()` 새 메서드 추가
- JWT 토큰 자동 헤더 추가

#### AddAssetFromSearchView 수정
- 하드코딩된 사용자 ID 제거
- `@EnvironmentObject var authService: AuthenticationService` 추가
- 간단한 API 엔드포인트 사용 (`/api/portfolio/assets`)

### 테스트 결과

```bash
# 회원가입 성공
curl -X POST http://localhost:8080/auth/register -d '{"email":"test@example.com","password":"password123"}'
# → JWT 토큰 반환

# 로그인 성공  
curl -X POST http://localhost:8080/auth/login -d '{"email":"test@example.com","password":"password123"}'
# → JWT 토큰 반환

# 토큰 검증 성공
curl -X GET http://localhost:8080/auth/me -H "Authorization: Bearer {token}"
# → 사용자 정보 반환

# 포트폴리오 자산 추가 성공
curl -X POST http://localhost:8080/api/users/{user_id}/portfolio/assets -H "Authorization: Bearer {token}" -d '{...}'
# → 자산 추가 성공, 실시간 가격 반영
```

### 교훈

1. **완전한 인증 플로우 구현**: 테스트용 하드코딩 제거 필요
2. **일관된 사용자 ID 사용**: 프론트엔드와 백엔드 모두 동일한 소스에서 사용자 ID 획득
3. **JWT 미들웨어 활용**: Axum의 FromRequestParts 트레이트로 깔끔한 인증 처리
4. **마이그레이션 관리**: 새로운 기능 추가 시 스키마 변경사항 체크

### 최종 상태

✅ **완전한 인증 시스템 구현 완료**
- 회원가입/로그인/JWT 검증 모든 기능 동작
- iOS 앱과 백엔드 완전 연동
- 실제 사용자별 포트폴리오 관리
- Foreign key constraint 문제 완전 해결

---
**작성일**: 2025-07-30~31  
**해결 소요 시간**: 약 3시간  
**최종 상태**: ✅ Phase 3 완료 (JWT 인증 시스템)