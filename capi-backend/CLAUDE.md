# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project Overview

This is a Rust backend for "capi" - a zero-cost abstraction portfolio tracking API built with Axum and PostgreSQL. The backend integrates with Pyth Network for real-time crypto and stock prices, following strict zero-cost abstraction principles for optimal performance.

## Build and Development Commands

### Development Server
```bash
# Start development server with auto-reload
cargo watch -x "run"

# Manual build and run
cargo build
cargo run
```

### Database Operations
```bash
# Run database migrations
sqlx migrate run

# Create new migration
sqlx migrate add <migration_name>

# Reset database (development only)
sqlx database reset
```

### Testing and Quality
```bash
# Run all tests
cargo test

# Run tests with output
cargo test -- --nocapture

# Run specific test
cargo test test_name

# Performance benchmarks
cargo bench

# Check compilation without building
cargo check

# Format code
cargo fmt

# Lint code
cargo clippy
```

### Environment Setup
```bash
# Required environment variables in .env
DATABASE_URL=postgresql://username:password@localhost/capi_db
HOST=127.0.0.1
PORT=8080
PYTH_HERMES_URL=https://hermes.pyth.network
MAX_CONNECTIONS=10
CONNECTION_TIMEOUT=30
POOL_TIMEOUT=30
```

## Architecture

### Zero-Cost Abstraction Design
The codebase follows strict zero-cost abstraction principles:
- **Static Dispatch**: All service calls use generics and traits to eliminate runtime overhead
- **Compile-time Optimization**: Extensive use of `#[inline(always)]`, const functions, and compile-time verification
- **Memory Efficiency**: SmallVec, object pooling, and string interning for minimal allocations
- **Type Safety**: Phantom types and compile-time state verification via SQLx macros

### Core Components
- **Config (`src/config.rs`)**: Global configuration using `OnceLock` for zero-cost access
- **Database (`src/database.rs`)**: Zero-cost database pool wrapper with compile-time query verification
- **Services (`src/services/`)**: Business logic layer with `PythService` for real-time price feeds
- **Handlers (`src/handlers/`)**: Axum HTTP handlers organized by domain (assets, prices, portfolio)
- **Models (`src/models/`)**: Data structures with Serde serialization and SQLx row mapping
- **Repositories (`src/repositories/`)**: Data access layer with compile-time SQL verification
- **Utils (`src/utils/`)**: Error handling, validation, and shared utilities

### Request Flow
1. Axum router dispatches to appropriate handler
2. Handler validates input and calls service layer
3. Service layer uses repository for data access or external API calls
4. Database operations use compile-time verified queries via SQLx macros
5. Response serialized via Serde with zero-copy optimizations where possible

### Key Patterns
- **Singleton Services**: Global services (Config, DatabasePool, PythService) use `OnceLock` for zero-cost access
- **Error Handling**: Custom `AppError` type with `thiserror` for zero-cost error propagation  
- **Async/Await**: Full async support with Tokio runtime optimizations
- **CORS Configuration**: Configured for iOS app integration with specific origins

### API Endpoints Structure
- **Phase 1 (Public)**: `/api/prices`, `/api/portfolio/demo`, `/health`
- **Phase 2 (Auth)**: `/auth/*` endpoints for JWT authentication
- **Phase 3 (Protected)**: `/api/portfolio`, `/api/users/{user_id}/portfolio/*`
- **Phase 4 (Analytics)**: History and chart data endpoints

## Database Schema

### Migration System
- Migrations in `migrations/` directory with numbered SQL files
- Automatic migration on startup via `sqlx::migrate!("./migrations")`
- Schema includes users, portfolio_assets, asset_types, market_data tables
- Uses PostgreSQL-specific types (UUID, DECIMAL, TIMESTAMP WITH TIME ZONE)

### Connection Management
- Connection pooling via SQLx with configurable limits
- Compile-time query verification prevents SQL injection
- Transaction support with automatic rollback on errors
- Health check queries for monitoring

## Development Notes

### Performance Optimizations
- Release profile configured for maximum optimization (LTO, single codegen unit)
- SIMD JSON parsing with `simd-json` crate
- Memory-efficient data structures (`SmallVec`, `TinyVec`)
- Object pooling for frequently allocated types

### External Integrations
- **Pyth Network**: Real-time price feeds for crypto and traditional assets
- **PostgreSQL**: Primary data store with connection pooling
- **iOS App**: CORS configured for mobile app integration

### Code Organization
- Domain-driven structure with clear separation of concerns
- Shared error types and utilities across modules
- Consistent use of Rust idioms and zero-cost abstractions
- Extensive inline documentation for complex optimizations

### Current Implementation Status
- Phase 1: Basic price service and demo endpoints (in progress)
- Phase 2-4: Authentication, portfolio management, and analytics (planned)
- See `IMPLEMENTATION_PLAN.md` for detailed roadmap

## Task Management Requirements

**IMPORTANT**: After completing any development work or making significant changes, you MUST update the `BACKEND_TASK.md` file to reflect:

1. **Current Status Updates**: Update the completion status of relevant tasks
2. **New Features Implemented**: Add details of any new functionality to the appropriate sections
3. **API Changes**: Update the API endpoint documentation if new routes are added
4. **Database Changes**: Document any new migrations or schema modifications
5. **Progress Tracking**: Update the development journal with current date and accomplishments
6. **Next Steps**: Adjust the priority and planning sections based on current progress

The `BACKEND_TASK.md` file serves as the project's source of truth for development status and should always be kept current with actual implementation progress.