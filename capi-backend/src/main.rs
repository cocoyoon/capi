//! CAPI Backend - Zero-Cost Abstraction Portfolio Tracker
//! 
//! Real-time portfolio tracking with Pyth Network integration

use axum::{
    routing::{get, post, put, delete},
    Router,
};
use tower_http::cors::CorsLayer;
use tracing_subscriber::{layer::SubscriberExt, util::SubscriberInitExt};

mod handlers;
mod services;
mod models;
mod config;
mod database;
mod repositories;
mod utils;

#[tokio::main]
async fn main() -> Result<(), Box<dyn std::error::Error>> {
    // Initialize tracing for structured logging
    tracing_subscriber::registry()
        .with(
            tracing_subscriber::EnvFilter::try_from_default_env()
                .unwrap_or_else(|_| "capi_backend=debug,tower_http=debug".into()),
        )
        .with(tracing_subscriber::fmt::layer())
        .init();

    tracing::info!("🚀 Starting CAPI Backend Server");

    // Initialize configuration
    config::Config::init()
        .map_err(|e| {
            tracing::error!("Failed to initialize config: {}", e);
            e
        })?;

    // Initialize Pyth service HTTP client
    services::PythService::init()
        .map_err(|e| {
            tracing::error!("Failed to initialize Pyth service: {}", e);
            e
        })?;

    // Initialize database connection
    database::DatabasePool::init().await
        .map_err(|e| {
            tracing::error!("Failed to initialize database: {}", e);
            e
        })?;

    let config = config::Config::get();
    
    // Build application router with CORS for iOS app
    let app = Router::new()
        // Authentication endpoints (public)
        .route("/auth/register", post(handlers::auth::register))
        .route("/auth/login", post(handlers::auth::login))
        .route("/auth/me", get(handlers::auth::get_current_user))
        .route("/auth/refresh", post(handlers::auth::refresh_token))
        .route("/auth/logout", post(handlers::auth::logout))
        
        // Asset search endpoints (public)
        .route("/api/assets/search", get(handlers::assets::search_assets))
        .route("/api/assets/types", get(handlers::assets::get_asset_types))
        
        // Real-time price endpoints (public)
        .route("/api/prices", get(handlers::prices::get_prices))
        .route("/api/prices/feeds", get(handlers::prices::get_prices_by_feed_ids))
        .route("/api/prices/supported", get(handlers::prices::get_supported_tickers))
        
        // User portfolio endpoints (protected)
        .route("/api/users/:user_id/portfolio", get(handlers::portfolio::get_user_portfolio))
        .route("/api/users/:user_id/portfolio/assets", post(handlers::portfolio::add_asset_to_portfolio))
        .route("/api/users/:user_id/portfolio/assets/:asset_id", put(handlers::portfolio::update_portfolio_asset))
        .route("/api/users/:user_id/portfolio/assets/:asset_id", delete(handlers::portfolio::remove_asset_from_portfolio))
        
        // Simple portfolio endpoint (for current user - protected)
        .route("/api/portfolio", get(handlers::portfolio::get_current_user_portfolio))
        .route("/api/portfolio/assets", post(handlers::portfolio::add_asset_to_current_user_portfolio))
        
        // Demo portfolio endpoint (public)
        .route("/api/portfolio/demo", get(handlers::portfolio::get_demo_portfolio))
        
        // Daily chart endpoints (protected)
        .route("/api/portfolio/chart/today", get(handlers::portfolio::get_today_chart_data))
        .route("/api/portfolio/chart/snapshot", post(handlers::portfolio::create_manual_snapshot))
        
        // Health check
        .route("/health", get(health_check))
        .route("/", get(root))
        
        // Enable CORS for iOS app development
        .layer(
            CorsLayer::new()
                .allow_origin("http://localhost:3000".parse::<axum::http::HeaderValue>()?)
                .allow_origin("capacitor://localhost".parse::<axum::http::HeaderValue>()?)
                .allow_methods([
                    axum::http::Method::GET,
                    axum::http::Method::POST,
                    axum::http::Method::PUT,
                    axum::http::Method::DELETE,
                ])
                .allow_headers([
                    axum::http::header::CONTENT_TYPE,
                    axum::http::header::AUTHORIZATION,
                ])
        );

    // Start background schedulers
    tracing::info!("🕰️ Starting background schedulers");
    tokio::spawn(async {
        services::SnapshotScheduler::start_all().await;
    });

    // Start server
    let addr = config.server_address();
    tracing::info!("🌐 Server listening on http://{}", addr);
    tracing::info!("📊 Available endpoints:");
    tracing::info!("🔐 Authentication:");
    tracing::info!("  POST /auth/register");
    tracing::info!("  POST /auth/login");
    tracing::info!("  GET  /auth/me (protected)");
    tracing::info!("  POST /auth/refresh (protected)");
    tracing::info!("  POST /auth/logout (protected)");
    tracing::info!("🔍 Assets:");
    tracing::info!("  GET  /api/assets/search?query=NVIDIA");
    tracing::info!("  GET  /api/assets/types");
    tracing::info!("💰 Prices:");
    tracing::info!("  GET  /api/prices?tickers=BTC,ETH");
    tracing::info!("  GET  /api/prices/feeds?feed_ids=e62df6...");
    tracing::info!("  GET  /api/prices/supported");
    tracing::info!("📊 Portfolio:");
    tracing::info!("  GET  /api/portfolio (protected)");
    tracing::info!("  GET  /api/users/{{user_id}}/portfolio (protected)");
    tracing::info!("  POST /api/users/{{user_id}}/portfolio/assets (protected)");
    tracing::info!("  PUT  /api/users/{{user_id}}/portfolio/assets/{{asset_id}} (protected)");
    tracing::info!("  DEL  /api/users/{{user_id}}/portfolio/assets/{{asset_id}} (protected)");
    tracing::info!("  GET  /api/portfolio/demo");
    tracing::info!("📈 Daily Charts:");
    tracing::info!("  GET  /api/portfolio/chart/today (protected)");
    tracing::info!("  POST /api/portfolio/chart/snapshot (protected)");
    tracing::info!("🏥 Health:");
    tracing::info!("  GET  /health");

    let listener = tokio::net::TcpListener::bind(&addr).await?;
    
    axum::serve(listener, app)
        .await
        .map_err(|e| {
            tracing::error!("Server error: {}", e);
            e
        })?;

    Ok(())
}

/// Root endpoint
async fn root() -> &'static str {
    "🚀 CAPI Backend API - Zero-Cost Portfolio Tracker"
}

/// Health check endpoint
async fn health_check() -> axum::Json<serde_json::Value> {
    use serde_json::json;
    
    // TODO: Add database and Pyth API health checks
    axum::Json(json!({
        "status": "healthy",
        "timestamp": chrono::Utc::now(),
        "version": env!("CARGO_PKG_VERSION"),
        "services": {
            "database": "not_implemented", 
            "pyth_api": "available"
        }
    }))
}
