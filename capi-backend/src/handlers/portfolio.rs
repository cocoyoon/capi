//! Portfolio handlers for user asset management

use axum::{Json, extract::{Path, Query}};
use serde::{Serialize, Deserialize};
use std::{collections::HashMap, str::FromStr};
use uuid::Uuid;
use crate::{
    services::{PythService, pyth_service::{PriceUpdate, PriceFeedUpdate}, DailySnapshotService},
    repositories::AssetRepository,
    models::{portfolio::UpdateUserAssetRequest, daily_snapshot::DailyChartResponse},
    utils::{errors::{AppError, Result}, jwt::AuthenticatedUser},
};
use rust_decimal::Decimal;

/// Demo portfolio response matching iOS app expectations
#[derive(Debug, Serialize)]
pub struct DemoPortfolioResponse {
    pub total_value: String,
    pub total_invested: String, 
    pub profit_loss: String,
    pub profit_loss_percent: String,
    pub daily_change: String,
    pub daily_change_percent: String,
    pub assets: Vec<DemoAsset>,
    pub last_updated: chrono::DateTime<chrono::Utc>,
}

/// Demo asset with real-time pricing
#[derive(Debug, Serialize)]
pub struct DemoAsset {
    pub id: String,
    pub ticker: String,
    pub name: String,
    pub quantity: String,
    pub average_price: String,
    pub current_price: String,
    pub total_value: String,
    pub profit_loss: String,
    pub profit_loss_percent: String,
    pub created_at: chrono::DateTime<chrono::Utc>,
}

/// Demo portfolio endpoint with hardcoded assets but real-time prices
/// 
/// # Example
/// GET /api/portfolio/demo
pub async fn get_demo_portfolio() -> Json<DemoPortfolioResponse> {
    tracing::info!("Fetching demo portfolio with real-time prices");
    
    let pyth_service = PythService::new();
    
    // Demo portfolio for showcase - different from user's actual portfolio
    // This represents a sample portfolio for demonstration purposes
    let demo_assets = vec![
        DemoAssetConfig {
            ticker: "BTC",
            name: "Bitcoin",
            quantity: "0.5",
            average_price: "42000.0",
        },
        DemoAssetConfig {
            ticker: "ETH", 
            name: "Ethereum",
            quantity: "2.0",
            average_price: "2500.0",
        },
        DemoAssetConfig {
            ticker: "AAPL",
            name: "Apple Inc.",
            quantity: "10.0",
            average_price: "180.0",
        },
        DemoAssetConfig {
            ticker: "SOL",
            name: "Solana",
            quantity: "25.0",
            average_price: "85.0",
        },
    ];
    
    let tickers: Vec<String> = demo_assets.iter()
        .map(|asset| asset.ticker.to_string())
        .collect();
    
    // Get real-time prices from Pyth Network
    let price_updates = match pyth_service.get_latest_prices(&tickers).await {
        Ok(updates) => updates,
        Err(e) => {
            tracing::error!("Failed to fetch prices: {}", e);
            Vec::new()
        }
    };
    let mut price_map = create_price_map(price_updates);
    
    // Calculate portfolio with real-time prices
    let mut total_value = Decimal::ZERO;
    let mut total_invested = Decimal::ZERO;
    let mut assets = Vec::with_capacity(demo_assets.len());
    
    for (index, asset_config) in demo_assets.iter().enumerate() {
        let quantity = match parse_decimal(asset_config.quantity) {
            Ok(q) => q,
            Err(e) => {
                tracing::error!("Invalid quantity: {}", e);
                continue;
            }
        };
        let avg_price = match parse_decimal(asset_config.average_price) {
            Ok(p) => p,
            Err(e) => {
                tracing::error!("Invalid average price: {}", e);
                continue;
            }
        };
        
        // Use real-time price or fallback to average price
        let current_price = price_map.remove(asset_config.ticker)
            .unwrap_or(avg_price);
        
        let asset_value = quantity * current_price;
        let invested = quantity * avg_price;
        let profit_loss = asset_value - invested;
        let profit_loss_percent = calculate_percentage(profit_loss, invested);
        
        tracing::debug!(
            "💰 {}: qty={}, avg_price=${}, current_price=${}, value=${}, P/L=${} ({}%)",
            asset_config.ticker,
            quantity,
            avg_price,
            current_price,
            asset_value,
            profit_loss,
            profit_loss_percent
        );
        
        total_value += asset_value;
        total_invested += invested;
        
        assets.push(DemoAsset {
            id: format!("demo-asset-{}", index + 1),
            ticker: asset_config.ticker.to_string(),
            name: asset_config.name.to_string(),
            quantity: quantity.to_string(),
            average_price: avg_price.to_string(),
            current_price: current_price.to_string(),
            total_value: asset_value.to_string(),
            profit_loss: profit_loss.to_string(),
            profit_loss_percent: profit_loss_percent.to_string(),
            created_at: chrono::Utc::now() - chrono::Duration::days(30), // Mock creation date
        });
    }
    
    // Calculate overall portfolio metrics
    let total_profit_loss = total_value - total_invested;
    let total_profit_loss_percent = calculate_percentage(total_profit_loss, total_invested);
    
    // Use actual profit/loss as daily change (since we're showing real-time data)
    let daily_change = total_profit_loss;
    let daily_change_percent = total_profit_loss_percent;
    
    tracing::info!(
        "📊 Demo portfolio calculated: total_value=${}, total_invested=${}, profit_loss=${} ({}%)", 
        total_value, 
        total_invested,
        total_profit_loss,
        total_profit_loss_percent
    );
    
    Json(DemoPortfolioResponse {
        total_value: total_value.to_string(),
        total_invested: total_invested.to_string(),
        profit_loss: total_profit_loss.to_string(),
        profit_loss_percent: total_profit_loss_percent.to_string(),
        daily_change: daily_change.to_string(),
        daily_change_percent: daily_change_percent.to_string(),
        assets,
        last_updated: chrono::Utc::now(),
    })
}

/// Portfolio query parameters
#[derive(Debug, Deserialize)]
pub struct PortfolioQuery {
    pub include_summary: Option<bool>,
}

/// Request for adding an asset to portfolio
#[derive(Debug, Deserialize)]
pub struct AddAssetRequest {
    pub ticker: String,
    pub name: String,
    pub quantity: Decimal,
    pub average_price: Decimal,
}

/// Real user portfolio response
#[derive(Debug, Serialize)]
pub struct UserPortfolioResponse {
    pub user_id: String,
    pub total_value: String,
    pub total_invested: String,
    pub profit_loss: String,
    pub profit_loss_percent: String,
    pub daily_change: String,
    pub daily_change_percent: String,
    pub assets: Vec<UserPortfolioAsset>,
    pub last_updated: chrono::DateTime<chrono::Utc>,
}

#[derive(Debug, Serialize)]
pub struct UserPortfolioAsset {
    pub id: String,
    pub ticker: String,
    pub name: String,
    pub quantity: String,
    pub average_price: String,
    pub current_price: String,
    pub total_value: String,
    pub profit_loss: String,
    pub profit_loss_percent: String,
    pub created_at: chrono::DateTime<chrono::Utc>,
}

/// Get user's portfolio with real-time pricing from database
/// 
/// # Example
/// GET /api/users/{user_id}/portfolio OR /api/portfolio (for current user)
pub async fn get_user_portfolio(
    Path(user_id): Path<Uuid>,
    Query(_query): Query<PortfolioQuery>
) -> Result<Json<UserPortfolioResponse>> {
    tracing::info!("Fetching portfolio for user: {}", user_id);
    
    // Get user's assets from database with details
    let user_assets = AssetRepository::find_by_user_id_with_details(user_id).await
        .map_err(|e| {
            tracing::error!("Failed to fetch user assets: {}", e);
            e
        })?;
    
    if user_assets.is_empty() {
        tracing::info!("User {} has no assets", user_id);
        return Ok(Json(UserPortfolioResponse {
            user_id: user_id.to_string(),
            total_value: "0.00".to_string(),
            total_invested: "0.00".to_string(),
            profit_loss: "0.00".to_string(),
            profit_loss_percent: "0.00".to_string(),
            daily_change: "0.00".to_string(),
            daily_change_percent: "0.00".to_string(),
            assets: Vec::new(),
            last_updated: chrono::Utc::now(),
        }));
    }
    
    let pyth_service = PythService::new();
    let feed_ids: Vec<String> = user_assets.iter()
        .map(|asset| asset.price_feed_id.clone())
        .collect();
    
    // Get real-time prices from Pyth Network
    let price_updates = match pyth_service.get_latest_prices_by_feed_ids(&feed_ids).await {
        Ok(updates) => updates,
        Err(e) => {
            tracing::error!("Failed to fetch prices: {}", e);
            Vec::new()
        }
    };
    let mut price_map = create_price_map_by_feed(price_updates);
    
    // Calculate portfolio with real-time prices
    let mut total_value = Decimal::ZERO;
    let mut total_invested = Decimal::ZERO;
    let mut assets = Vec::with_capacity(user_assets.len());
    
    for user_asset in user_assets.iter() {
        // Use real-time price or fallback to average price
        let current_price = price_map.remove(&user_asset.price_feed_id)
            .unwrap_or(user_asset.average_price);
        
        let asset_value = user_asset.quantity * current_price;
        let invested = user_asset.quantity * user_asset.average_price;
        let profit_loss = asset_value - invested;
        let profit_loss_percent = calculate_percentage(profit_loss, invested);
        
        tracing::debug!(
            "📊 {}: qty={}, avg_price=${}, current_price=${}, value=${}, P/L=${} ({}%)",
            user_asset.display_symbol.as_ref().unwrap_or(&format!("{}/{}", user_asset.base, user_asset.quote_currency)),
            user_asset.quantity,
            user_asset.average_price,
            current_price,
            asset_value,
            profit_loss,  
            profit_loss_percent
        );
        
        total_value += asset_value;
        total_invested += invested;
        
        assets.push(UserPortfolioAsset {
            id: user_asset.id.to_string(),
            ticker: user_asset.display_symbol.clone().unwrap_or_else(|| format!("{}/{}", user_asset.base, user_asset.quote_currency)),
            name: user_asset.base.clone(),
            quantity: user_asset.quantity.to_string(),
            average_price: user_asset.average_price.to_string(),
            current_price: current_price.to_string(),
            total_value: asset_value.to_string(),
            profit_loss: profit_loss.to_string(),
            profit_loss_percent: profit_loss_percent.to_string(),
            created_at: user_asset.created_at,
        });
    }
    
    // Calculate overall portfolio metrics
    let total_profit_loss = total_value - total_invested;
    let total_profit_loss_percent = calculate_percentage(total_profit_loss, total_invested);
    
    // Use actual profit/loss as daily change (since we're showing real-time data)
    let daily_change = total_profit_loss;
    let daily_change_percent = total_profit_loss_percent;
    
    tracing::info!(
        "📊 User portfolio calculated: user={}, total_value=${}, total_invested=${}, profit_loss=${} ({}%)", 
        user_id,
        total_value, 
        total_invested,
        total_profit_loss,
        total_profit_loss_percent
    );
    
    Ok(Json(UserPortfolioResponse {
        user_id: user_id.to_string(),
        total_value: total_value.to_string(),
        total_invested: total_invested.to_string(),
        profit_loss: total_profit_loss.to_string(),
        profit_loss_percent: total_profit_loss_percent.to_string(),
        daily_change: daily_change.to_string(),
        daily_change_percent: daily_change_percent.to_string(),
        assets,
        last_updated: chrono::Utc::now(),
    }))
}

/// Get current user's portfolio (simplified endpoint)
/// 
/// # Example
/// GET /api/portfolio
pub async fn get_current_user_portfolio(
    authenticated_user: AuthenticatedUser,
    Query(query): Query<PortfolioQuery>
) -> Result<Json<UserPortfolioResponse>> {
    tracing::info!("Fetching portfolio for authenticated user: {}", authenticated_user.user_id);
    
    get_user_portfolio(Path(authenticated_user.user_id), Query(query)).await
}

/// Add asset to current user's portfolio (simplified endpoint)
/// 
/// # Example
/// POST /api/portfolio/assets
pub async fn add_asset_to_current_user_portfolio(
    authenticated_user: AuthenticatedUser,
    Json(request): Json<AddAssetRequest>
) -> Result<Json<serde_json::Value>> {
    tracing::info!("Adding asset {} to portfolio for authenticated user: {}", request.ticker, authenticated_user.user_id);
    
    add_asset_to_portfolio(Path(authenticated_user.user_id), Json(request)).await
}

/// Add asset to user's portfolio with Pyth feed ID lookup
/// 
/// # Example  
/// POST /api/users/{user_id}/portfolio/assets
/// Body: {"ticker": "BTC", "name": "Bitcoin", "quantity": "0.5", "average_price": "45000"}
pub async fn add_asset_to_portfolio(
    Path(user_id): Path<Uuid>,
    Json(request): Json<AddAssetRequest>
) -> Result<Json<serde_json::Value>> {
    tracing::info!("Adding asset {} to portfolio for user: {}", request.ticker, user_id);
    
    // Validate request
    if request.quantity <= Decimal::ZERO {
        return Err(AppError::BadRequest { message: "Quantity must be greater than zero".to_string() });
    }
    if request.average_price <= Decimal::ZERO {
        return Err(AppError::BadRequest { message: "Average price must be greater than zero".to_string() });
    }
    
    // Get Pyth feed ID for the ticker
    let pyth_service = PythService::new();
    let feed_id = pyth_service.get_best_feed_id_for_ticker(&request.ticker).await
        .map_err(|e| {
            tracing::error!("Failed to get feed ID for {}: {}", request.ticker, e);
            AppError::BadRequest { message: format!("Unable to find price feed for ticker: {}", request.ticker) }
        })?;
    
    // Find or create asset in assets table
    let asset = AssetRepository::find_or_create_asset(
        &request.ticker,
        &request.name,
        &feed_id,
    ).await?;
    
    // Create portfolio entry
    let create_request = crate::models::portfolio::CreateUserAssetRequest {
        asset_id: asset.id,
        quantity: request.quantity,
        average_price: request.average_price,
    };
    
    let created_asset = AssetRepository::create(user_id, create_request, &asset).await?;
    
    tracing::info!("Asset {} added to portfolio for user: {}", request.ticker, user_id);
    
    Ok(Json(serde_json::json!({
        "message": "Asset added to portfolio",
        "asset": {
            "id": created_asset.id,
            "user_id": created_asset.user_id,
            "asset_id": created_asset.asset_id,
            "ticker": asset.display_symbol.unwrap_or_else(|| format!("{}/{}", asset.base, asset.quote_currency)),
            "name": asset.base,
            "quantity": created_asset.quantity.to_string(),
            "average_price": created_asset.average_price.to_string(),
            "total_invested": created_asset.total_invested.to_string(),
            "pyth_feed_id": asset.price_feed_id,
            "created_at": created_asset.created_at
        }
    })))
}

/// Update asset in user's portfolio
/// 
/// # Example
/// PUT /api/users/{user_id}/portfolio/assets/{asset_id}
pub async fn update_portfolio_asset(
    Path((user_id, asset_id)): Path<(Uuid, Uuid)>,
    Json(request): Json<UpdateUserAssetRequest>
) -> Result<Json<serde_json::Value>> {
    tracing::info!("Updating asset {} in portfolio for user: {}", asset_id, user_id);
    
    // Update asset in database (asset_id here is actually portfolio_asset_id)
    let updated_asset = AssetRepository::update(asset_id, user_id, request).await?;
    
    tracing::info!("Asset {} updated in portfolio for user: {}", asset_id, user_id);
    
    Ok(Json(serde_json::json!({
        "message": "Asset updated in portfolio",
        "asset": {
            "id": updated_asset.id,
            "user_id": updated_asset.user_id,
            "asset_id": updated_asset.asset_id,
            "quantity": updated_asset.quantity.to_string(),
            "average_price": updated_asset.average_price.to_string(),
            "total_invested": updated_asset.total_invested.to_string(),
            "updated_at": updated_asset.updated_at
        }
    })))
}

/// Remove asset from user's portfolio
/// 
/// # Example
/// DELETE /api/users/{user_id}/portfolio/assets/{asset_id}
pub async fn remove_asset_from_portfolio(
    Path((user_id, asset_id)): Path<(Uuid, Uuid)>
) -> Result<Json<serde_json::Value>> {
    tracing::info!("Removing asset {} from portfolio for user: {}", asset_id, user_id);
    
    // Delete asset from database
    AssetRepository::delete(asset_id, user_id).await?;
    
    tracing::info!("Asset {} removed from portfolio for user: {}", asset_id, user_id);
    
    Ok(Json(serde_json::json!({
        "message": "Asset removed from portfolio",
        "user_id": user_id,
        "asset_id": asset_id
    })))
}

/// Configuration for demo assets
#[derive(Debug)]
struct DemoAssetConfig {
    ticker: &'static str,
    name: &'static str,
    quantity: &'static str,
    average_price: &'static str,
}

/// Configuration for user assets
#[derive(Debug)]
struct UserAssetConfig {
    id: &'static str,
    ticker: &'static str,
    name: &'static str,
    quantity: &'static str,
    average_price: &'static str,
}

/// Create price lookup map from Pyth updates
#[inline(always)]
fn create_price_map(price_updates: Vec<PriceUpdate>) -> HashMap<String, Decimal> {
    let mut price_map = HashMap::with_capacity(price_updates.len());
    for update in price_updates {
        price_map.insert(update.ticker.to_string(), update.price);
    }
    price_map
}

/// Create price lookup map from Pyth updates
#[inline(always)]
fn create_price_map_by_feed(price_updates: Vec<PriceFeedUpdate>) -> HashMap<String, Decimal> {
    let mut price_map = HashMap::with_capacity(price_updates.len());
    for update in price_updates {
        price_map.insert(update.feed_id, update.price);
    }
    price_map
}

/// Parse decimal string with error handling
#[inline(always)]
fn parse_decimal(value: &str) -> Result<Decimal> {
    Decimal::from_str(value)
        .map_err(|_| AppError::BadRequest { message: format!("Invalid decimal value: {}", value) })
}

/// Calculate percentage with zero division protection
#[inline(always)]
fn calculate_percentage(numerator: Decimal, denominator: Decimal) -> Decimal {
    if denominator > Decimal::ZERO {
        (numerator / denominator) * Decimal::from(100)
    } else {
        Decimal::ZERO
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use rust_decimal_macros::dec;

    #[test]
    fn test_percentage_calculation() {
        let profit = dec!(1000);
        let invested = dec!(5000);
        let percentage = calculate_percentage(profit, invested);
        
        assert_eq!(percentage, dec!(20)); // 20%
    }
    
    #[test]
    fn test_zero_division_protection() {
        let profit = dec!(100);
        let invested = dec!(0);
        let percentage = calculate_percentage(profit, invested);
        
        assert_eq!(percentage, dec!(0));
    }
    
    #[test]
    fn test_parse_decimal() {
        assert!(parse_decimal("123.45").is_ok());
        assert!(parse_decimal("invalid").is_err());
    }
}

/// Get today's chart data for authenticated user
/// 
/// # Example
/// GET /api/portfolio/chart/today
pub async fn get_today_chart_data(
    user: AuthenticatedUser,
) -> Result<Json<DailyChartResponse>> {
    tracing::info!("Fetching today's chart data for user: {}", user.user_id);
    
    let chart_data = DailySnapshotService::get_today_chart_data(user.user_id).await?;
    
    tracing::info!(
        "Retrieved {} data points for user {} today", 
        chart_data.snapshots.len(), 
        user.user_id
    );
    
    Ok(Json(chart_data))
}

/// Manually trigger a snapshot for authenticated user (for testing)
/// 
/// # Example
/// POST /api/portfolio/chart/snapshot
pub async fn create_manual_snapshot(
    user: AuthenticatedUser,
) -> Result<Json<serde_json::Value>> {
    tracing::info!("Creating manual snapshot for user: {}", user.user_id);
    
    let snapshot = DailySnapshotService::create_user_snapshot(user.user_id).await?;
    
    Ok(Json(serde_json::json!({
        "message": "Snapshot created successfully",
        "snapshot": {
            "id": snapshot.id,
            "time": snapshot.formatted_time(),
            "portfolio_value": snapshot.portfolio_value.to_string(),
            "daily_change": snapshot.daily_change.to_string(),
            "daily_change_percent": snapshot.daily_change_percent.to_string()
        }
    })))
}