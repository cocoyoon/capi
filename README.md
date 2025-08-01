# CAPI - Portfolio Tracker 📈

> **Zero-cost abstraction portfolio tracking system** with real-time crypto and stock prices

A full-stack portfolio management application built with **SwiftUI** (iOS) and **Rust** (backend), featuring real-time price data from Pyth Network and comprehensive asset tracking capabilities.

## 🚀 Project Overview

CAPI is a modern portfolio tracking system designed for both individual users and professional investors. The system provides real-time asset pricing, portfolio analytics, and advanced features through a clean, native iOS interface backed by a high-performance Rust API.

### Key Features

- **Real-time Price Data**: 600+ assets via Pyth Network integration
- **Multi-Platform iOS App**: iPhone, iPad, Mac, and Vision Pro support
- **Zero-Cost Rust Backend**: High-performance API with PostgreSQL
- **Portfolio Analytics**: Real-time P&L, asset allocation, and performance tracking  
- **JWT Authentication**: Secure user management with Keychain storage
- **PRO Features**: DCA simulation, asset recommendations, and advanced analytics

## 🏗️ Architecture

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
                       │    Database     │
                       │ - User Data     │
                       │ - Portfolio     │
                       │ - Transactions  │
                       └─────────────────┘
```

## 📱 iOS App (capi-app)

### Technology Stack
- **SwiftUI** - Modern declarative UI framework
- **MVVM Architecture** - Structured state management
- **Swift Concurrency** - Async/await networking
- **Keychain Services** - Secure token storage
- **Swift Charts** - Portfolio visualization
- **StoreKit 2** - In-app purchases for PRO features

### Features
- **Portfolio Dashboard**: Real-time asset values and P&L tracking
- **Asset Management**: Add, edit, and remove portfolio positions
- **Search & Discovery**: Find assets from 600+ available tickers
- **Authentication**: Secure login with JWT token management
- **PRO Features**: DCA simulation and asset recommendations
- **Multi-Platform**: Native iOS, macOS, and visionOS support

### Quick Start
```bash
cd capi-app/capi
open capi.xcodeproj
# Build and run with Cmd+R in Xcode
```

## 🦀 Rust Backend (capi-backend)

### Technology Stack
- **Rust 1.75+** - Memory safety with zero-cost abstractions
- **Axum 0.7** - High-performance web framework
- **PostgreSQL 15+** - Primary database with SQLx
- **Pyth Network** - Real-time price data integration
- **JWT Authentication** - Secure user sessions
- **Docker** - Containerized deployment

### API Endpoints

#### Authentication
- `POST /auth/register` - User registration
- `POST /auth/login` - User login
- `GET /auth/me` - Current user info (protected)
- `POST /auth/refresh` - Token refresh (protected)
- `POST /auth/logout` - User logout (protected)

#### Portfolio Management
- `GET /api/portfolio` - User portfolio with real-time prices (protected)
- `POST /api/portfolio/assets` - Add portfolio asset (protected)
- `PUT /api/users/{user_id}/portfolio/assets/{id}` - Update asset (protected)
- `DELETE /api/users/{user_id}/portfolio/assets/{id}` - Remove asset (protected)
- `GET /api/portfolio/demo` - Demo portfolio (public)

#### Asset Search & Pricing
- `GET /api/assets/search?query={ticker}` - Search 600+ assets (public)
- `GET /api/prices?tickers={BTC,ETH}` - Real-time prices (public)
- `GET /api/prices/feeds?feed_ids={id1,id2}` - Feed-specific prices (public)

#### System
- `GET /health` - Health check
- `GET /` - API information

### Quick Start with Docker (Recommended)
```bash
cd capi-backend
./docker-start.sh
# Server starts at http://localhost:8080
```

### Local Development
```bash
cd capi-backend

# Setup PostgreSQL
createdb capi_db
cp .env.example .env
# Edit .env with your database credentials

# Run migrations
cargo install sqlx-cli
sqlx migrate run

# Start server
cargo run
```

## 🗄️ Database Schema

### Users Table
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

### Portfolio Assets Table
```sql
CREATE TABLE portfolio_assets (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id UUID REFERENCES users(id) ON DELETE CASCADE,
    name VARCHAR NOT NULL,
    ticker VARCHAR NOT NULL,
    quantity DECIMAL(20,8) NOT NULL CHECK (quantity > 0),
    average_price DECIMAL(20,8) NOT NULL CHECK (average_price > 0),
    pyth_feed_id VARCHAR, -- Auto-resolved Pyth Feed ID
    created_at TIMESTAMP DEFAULT NOW(),
    updated_at TIMESTAMP DEFAULT NOW()
);
```

## 🚀 Getting Started

### Prerequisites
- **iOS Development**: Xcode 15+, iOS 18.5+
- **Backend Development**: Rust 1.75+, PostgreSQL 15+
- **Docker** (recommended for backend)

### 1. Clone Repository
```bash
git clone https://github.com/cocoyoon/capi.git
cd capi
```

### 2. Backend Setup
```bash
cd capi-backend
./docker-start.sh
# Wait for "Server running on http://0.0.0.0:8080" message
```

### 3. iOS App Setup
```bash
cd ../capi-app/capi
open capi.xcodeproj
# Build and run in Xcode (Cmd+R)
```

### 4. Test Integration
```bash
# Test backend API
curl http://localhost:8080/health

# Test real-time portfolio
curl http://localhost:8080/api/portfolio/demo

# Search for assets
curl "http://localhost:8080/api/assets/search?query=bitcoin&limit=5"
```

## 📊 API Usage Examples

### Portfolio Management
```bash
# Get user portfolio with real-time prices
curl -H "Authorization: Bearer <jwt_token>" \
  http://localhost:8080/api/portfolio

# Add new asset to portfolio
curl -X POST -H "Content-Type: application/json" \
  -H "Authorization: Bearer <jwt_token>" \
  -d '{"ticker":"BTC","name":"Bitcoin","quantity":"0.5","average_price":"45000"}' \
  http://localhost:8080/api/portfolio/assets
```

### Asset Discovery
```bash
# Search for assets
curl "http://localhost:8080/api/assets/search?query=ethereum&limit=3"

# Get real-time prices
curl "http://localhost:8080/api/prices?tickers=BTC,ETH,AAPL"
```

## 🔧 Development

### Project Structure
```
capi/
├── capi-app/           # iOS SwiftUI Application
│   └── capi/
│       ├── capi.xcodeproj
│       ├── Models/     # Data models
│       ├── Views/      # SwiftUI views
│       ├── ViewModels/ # MVVM view models
│       └── Services/   # API and auth services
├── capi-backend/       # Rust Backend API
│   ├── src/
│   │   ├── handlers/   # HTTP route handlers
│   │   ├── models/     # Data structures
│   │   ├── repositories/ # Database access
│   │   ├── services/   # Business logic
│   │   └── utils/      # Shared utilities
│   ├── migrations/     # Database migrations
│   └── Dockerfile
└── README.md          # This file
```

### Code Style
- **iOS**: Swift style guide with SwiftUI best practices
- **Backend**: Rust formatting with `cargo fmt`
- **Database**: PostgreSQL with proper indexing and constraints

### Testing
```bash
# Backend tests
cd capi-backend
cargo test

# iOS tests  
# Open Xcode and run tests with Cmd+U
```

## 🌟 Features in Development

### Current (Phase 3) ✅
- [x] Real-time portfolio tracking
- [x] JWT authentication system
- [x] Asset search and pricing
- [x] Multi-platform iOS app
- [x] Docker deployment

### Upcoming (Phase 4)
- [ ] Transaction history management
- [ ] Advanced portfolio analytics
- [ ] Price alerts and notifications
- [ ] DCA (Dollar Cost Averaging) simulation
- [ ] Asset recommendation engine

### Future (Phase 5)
- [ ] Multi-exchange integration
- [ ] DeFi protocol tracking
- [ ] AI-powered portfolio optimization
- [ ] Social trading features

## 📈 Performance

### Backend Performance
- **Zero-cost abstractions**: Rust's memory safety without runtime overhead
- **Compile-time optimization**: SQLx query verification and Serde serialization
- **Connection pooling**: Optimized PostgreSQL connections
- **Real-time pricing**: Sub-second price updates from Pyth Network

### iOS Performance
- **Native SwiftUI**: Smooth 120fps animations on ProMotion displays
- **Efficient networking**: Swift async/await with proper cancellation
- **Memory management**: ARC with minimal retain cycles
- **Multi-platform**: Shared codebase across iPhone, iPad, Mac, Vision Pro

## 🔒 Security

- **JWT Authentication**: Secure token-based authentication
- **Keychain Storage**: iOS tokens stored in secure Keychain
- **Password Hashing**: bcrypt with salt rounds
- **CORS Configuration**: Restricted API access origins
- **SQL Injection Prevention**: Compile-time query verification
- **HTTPS Only**: Production deployment with TLS

## 📄 License

This project is licensed under the MIT License - see the [LICENSE](LICENSE) file for details.

## 🤝 Contributing

1. Fork the repository
2. Create a feature branch (`git checkout -b feature/amazing-feature`)
3. Commit your changes (`git commit -m 'Add some amazing feature'`)
4. Push to the branch (`git push origin feature/amazing-feature`)
5. Open a Pull Request

## 📞 Support

- **Issues**: [GitHub Issues](https://github.com/cocoyoon/capi/issues)
- **Documentation**: See individual README files in `capi-app/` and `capi-backend/`
- **API Docs**: Visit `http://localhost:8080/` when server is running

---

**Built with ❤️ using Rust and Swift**  
**Last Updated**: 2025-08-01  
**Version**: 0.1.0