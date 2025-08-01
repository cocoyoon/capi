# 📡 CAPI Backend API 명세서

## 🌍 Base URL
```
Development: http://localhost:8080
Production: https://api.capi.app
```

---

## 🔓 Phase 1: 공개 API (인증 불필요)

### **GET /api/prices**
실시간 자산 가격 조회

**Query Parameters:**
- `tickers` (required): 쉼표로 구분된 티커 목록 (예: "BTC,ETH,AAPL")

**Example Request:**
```bash
curl "http://localhost:8080/api/prices?tickers=BTC,ETH,AAPL"
```

**Example Response:**
```json
{
  "prices": {
    "BTC": {
      "ticker": "BTC",
      "price": "45000.50",
      "timestamp": "2025-07-29T10:30:00.000Z",
      "confidence": "25.00"
    },
    "ETH": {
      "ticker": "ETH", 
      "price": "2800.75",
      "timestamp": "2025-07-29T10:30:00.000Z",
      "confidence": "15.50"
    }
  },
  "timestamp": "2025-07-29T10:30:00.000Z"
}
```

**Error Response:**
```json
{
  "error": "price_feed_error",
  "message": "No price data for ticker: INVALID"
}
```

---

### **GET /api/portfolio/demo**
데모 포트폴리오 조회 (하드코딩된 샘플 데이터)

**Example Request:**
```bash
curl "http://localhost:8080/api/portfolio/demo"
```

**Example Response:**
```json
{
  "total_value": "25500.75",
  "total_invested": "20300.00", 
  "profit_loss": "5200.75",
  "profit_loss_percent": "25.61",
  "assets": [
    {
      "ticker": "BTC",
      "name": "Bitcoin",
      "quantity": "0.5",
      "average_price": "42000.00",
      "current_price": "45000.50",
      "total_value": "22500.25",
      "profit_loss": "1500.25",
      "profit_loss_percent": "7.14"
    },
    {
      "ticker": "ETH",
      "name": "Ethereum", 
      "quantity": "2.0",
      "average_price": "2500.00",
      "current_price": "2800.75",
      "total_value": "5601.50",
      "profit_loss": "601.50",
      "profit_loss_percent": "12.03"
    }
  ],
  "last_updated": "2025-07-29T10:30:00.000Z"
}
```

---

### **GET /health**
서버 상태 확인

**Example Response:**
```json
{
  "status": "healthy",
  "database": "connected",
  "pyth_api": "available", 
  "timestamp": "2025-07-29T10:30:00.000Z"
}
```

---

## 🔐 Phase 2: 인증 API

### **POST /auth/register**
사용자 회원가입

**Request Body:**
```json
{
  "email": "user@example.com",
  "password": "securepassword123"
}
```

**Success Response:**
```json
{
  "access_token": "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9...",
  "token_type": "Bearer",
  "expires_in": 86400,
  "user": {
    "id": "550e8400-e29b-41d4-a716-446655440000",
    "email": "user@example.com",
    "subscription_tier": "free",
    "created_at": "2025-07-29T10:30:00.000Z"
  }
}
```

**Error Response:**
```json
{
  "error": "validation_error",
  "message": "Email already exists"
}
```

---

### **POST /auth/login**
사용자 로그인

**Request Body:**
```json
{
  "email": "user@example.com", 
  "password": "securepassword123"
}
```

**Success Response:** (회원가입과 동일)

---

### **GET /auth/me**
현재 사용자 정보 조회

**Headers:**
```
Authorization: Bearer <jwt_token>
```

**Success Response:**
```json
{
  "id": "550e8400-e29b-41d4-a716-446655440000",
  "email": "user@example.com",
  "subscription_tier": "free",
  "created_at": "2025-07-29T10:30:00.000Z"
}
```

---

## 📊 Phase 3: 포트폴리오 관리 API (인증 필요)

### **GET /portfolio**
사용자 포트폴리오 조회

**Headers:**
```
Authorization: Bearer <jwt_token>
```

**Example Response:**
```json
{
  "total_value": "12345.67",
  "total_invested": "10000.00",
  "profit_loss": "2345.67", 
  "profit_loss_percent": "23.45",
  "daily_change": "234.56",
  "daily_change_percent": "1.94",
  "assets": [
    {
      "id": "asset-uuid-1",
      "ticker": "BTC",
      "name": "Bitcoin",
      "quantity": "0.5",
      "average_price": "42000.00",
      "current_price": "45000.50", 
      "total_value": "22500.25",
      "profit_loss": "1500.25",
      "profit_loss_percent": "7.14",
      "created_at": "2025-07-20T10:30:00.000Z"
    }
  ],
  "last_updated": "2025-07-29T10:30:00.000Z"
}
```

---

### **POST /portfolio/assets**
포트폴리오에 자산 추가

**Headers:**
```
Authorization: Bearer <jwt_token>
```

**Request Body:**
```json
{
  "ticker": "AAPL",
  "name": "Apple Inc.",
  "quantity": "10.0",
  "average_price": "180.50"
}
```

**Success Response:**
```json
{
  "id": "new-asset-uuid",
  "ticker": "AAPL",
  "name": "Apple Inc.",
  "quantity": "10.0", 
  "average_price": "180.50",
  "current_price": "185.75",
  "total_value": "1857.50",
  "profit_loss": "52.50",
  "profit_loss_percent": "2.91",
  "created_at": "2025-07-29T10:30:00.000Z"
}
```

**Error Response:**
```json
{
  "error": "validation_error",
  "message": "Ticker INVALID is not supported by Pyth Network"
}
```

---

### **PUT /portfolio/assets/{id}**
자산 정보 수정

**Headers:**
```
Authorization: Bearer <jwt_token>
```

**Request Body:**
```json
{
  "quantity": "15.0",
  "average_price": "175.00"
}
```

**Success Response:** (자산 정보 객체)

---

### **DELETE /portfolio/assets/{id}**
자산 삭제

**Headers:**
```
Authorization: Bearer <jwt_token>
```

**Success Response:**
```
204 No Content
```

---

## 📈 Phase 4: 히스토리 및 차트 API

### **GET /portfolio/history**
포트폴리오 히스토리 차트 데이터

**Headers:**
```
Authorization: Bearer <jwt_token>
```

**Query Parameters:**
- `period`: 1w, 1m, 3m, 1y (기본값: 1m)

**Example Request:**
```bash
curl -H "Authorization: Bearer <token>" \
  "http://localhost:8080/portfolio/history?period=1w"
```

**Example Response:**
```json
{
  "data_points": [
    {
      "date": "2025-07-22",
      "total_value": "12000.00"
    },
    {
      "date": "2025-07-23", 
      "total_value": "12150.50"
    },
    {
      "date": "2025-07-29",
      "total_value": "12345.67"
    }
  ],
  "period": "1w",
  "total_return": "345.67",
  "total_return_percent": "2.80"
}
```

---

### **GET /assets/{ticker}/history**
개별 자산 가격 히스토리

**Query Parameters:**
- `period`: 1w, 1m, 3m, 1y (기본값: 1m)

**Example Response:**
```json
{
  "ticker": "BTC",
  "prices": [
    {
      "date": "2025-07-22",
      "price": "43500.00"
    },
    {
      "date": "2025-07-29", 
      "price": "45000.50"
    }
  ],
  "period": "1w"
}
```

---

## 🚨 에러 코드 및 응답

### **HTTP 상태 코드**
- `200 OK`: 성공
- `201 Created`: 자산 생성 성공
- `204 No Content`: 삭제 성공
- `400 Bad Request`: 잘못된 요청
- `401 Unauthorized`: 인증 실패
- `403 Forbidden`: 권한 없음
- `404 Not Found`: 리소스 없음
- `429 Too Many Requests`: Rate limit 초과
- `500 Internal Server Error`: 서버 오류

### **에러 응답 구조**
```json
{
  "error": "error_type",
  "message": "Human readable error message",
  "details": {
    "field": "Additional error details"
  }
}
```

### **에러 타입**
- `validation_error`: 입력 데이터 검증 실패
- `unauthorized`: 인증 토큰 없음/무효
- `forbidden`: 권한 없음
- `not_found`: 요청한 리소스 없음
- `price_feed_error`: Pyth Network 연동 오류
- `database_error`: 데이터베이스 오류
- `rate_limit`: API 호출 제한 초과
- `internal_error`: 서버 내부 오류

---

## 🔧 인증 방식

### **JWT Bearer Token**
모든 보호된 엔드포인트는 다음 헤더 필요:
```
Authorization: Bearer <jwt_token>
```

### **토큰 만료**
- **만료 시간**: 24시간
- **갱신**: 만료 전 새 로그인 필요
- **저장**: iOS 앱에서 Keychain 사용 권장

---

## 📊 Rate Limiting

### **제한 사항**
- **공개 API**: 100 requests/minute per IP
- **인증 API**: 1000 requests/minute per user
- **Pyth Network**: 30 requests/10초 (내부 관리)

### **제한 초과 시**
```json
{
  "error": "rate_limit",
  "message": "Too many requests. Try again in 60 seconds.",
  "retry_after": 60
}
```

---

## 🧪 테스트 데이터

### **데모 포트폴리오 자산**
- **BTC**: 0.5개, 평단가 $42,000
- **ETH**: 2.0개, 평단가 $2,500  
- **AAPL**: 10주, 평단가 $180

### **지원 티커 (Phase 1)**
- **Crypto**: BTC, ETH, SOL
- **Stocks**: AAPL, TSLA, MSFT, GOOGL

---

**API 버전**: v1  
**마지막 업데이트**: 2025-07-29  
**상태**: Phase 1 구현 중 🚧