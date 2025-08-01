//! Asset repository for portfolio management

use sqlx::{query, query_as};
use uuid::Uuid;
use rust_decimal::Decimal;
use crate::{
    database::DatabasePool,
    utils::errors::{AppError, Result},
    models::{
        portfolio::{UserAsset, CreateUserAssetRequest, UpdateUserAssetRequest},
        asset::Asset,
    },
};

/// UserAsset with asset details from JOIN query
#[derive(Debug, Clone, sqlx::FromRow)]
pub struct UserAssetWithDetails {
    // Portfolio asset fields
    pub id: Uuid,
    pub user_id: Uuid,
    pub asset_id: Uuid,
    pub quantity: Decimal,
    pub average_price: Decimal,
    pub total_invested: Decimal,
    pub created_at: chrono::DateTime<chrono::Utc>,
    pub updated_at: chrono::DateTime<chrono::Utc>,
    
    // Asset detail fields
    pub price_feed_id: String,
    pub symbol: String,
    pub base: String,
    pub quote_currency: String,
    pub asset_type: String,
    pub display_symbol: Option<String>,
}

pub struct AssetRepository;

impl AssetRepository {
    /// Find or create asset by ticker and pyth feed ID
    pub async fn find_or_create_asset(
        ticker: &str, 
        name: &str,
        pyth_feed_id: &str
    ) -> Result<Asset> {
        let db = DatabasePool::get();
        
        // Try to find existing asset first
        if let Some(asset) = Self::find_asset_by_feed_id(pyth_feed_id).await? {
            return Ok(asset);
        }
        
        // Create new asset if not found
        let base = ticker.split('/').next().unwrap_or(ticker);
        let quote = ticker.split('/').nth(1).unwrap_or("USD");
        
        let asset = sqlx::query_as::<_, Asset>(
            r#"
            INSERT INTO assets (price_feed_id, symbol, base, quote_currency, asset_type, display_symbol)
            VALUES ($1, $2, $3, $4, $5, $6)
            RETURNING id, price_feed_id, symbol, base, quote_currency, asset_type, 
                      description, display_symbol, created_at, updated_at, is_active
            "#,
        )
        .bind(pyth_feed_id)
        .bind(format!("Crypto.{}", ticker)) // Assume crypto for now
        .bind(base)
        .bind(quote)
        .bind("Crypto") // Default to crypto
        .bind(ticker)
        .fetch_one(db.inner())
        .await
        .map_err(AppError::Database)?;

        Ok(asset)
    }
    
    /// Find asset by pyth feed ID
    pub async fn find_asset_by_feed_id(feed_id: &str) -> Result<Option<Asset>> {
        let db = DatabasePool::get();
        
        let asset = sqlx::query_as::<_, Asset>(
            r#"
            SELECT id, price_feed_id, symbol, base, quote_currency, asset_type, 
                   description, display_symbol, created_at, updated_at, is_active
            FROM assets
            WHERE price_feed_id = $1 AND is_active = true
            "#,
        )
        .bind(feed_id)
        .fetch_optional(db.inner())
        .await
        .map_err(AppError::Database)?;

        Ok(asset)
    }
    /// Get all assets for a user with asset details
    pub async fn find_by_user_id_with_details(user_id: Uuid) -> Result<Vec<UserAssetWithDetails>> {
        let db = DatabasePool::get();
        
        let assets = sqlx::query_as::<_, UserAssetWithDetails>(
            r#"
            SELECT 
                pa.id, pa.user_id, pa.asset_id, pa.quantity, pa.average_price, 
                (pa.quantity * pa.average_price) as total_invested, 
                pa.created_at, pa.updated_at,
                a.price_feed_id, a.symbol, a.base, a.quote_currency, 
                a.asset_type, a.display_symbol
            FROM portfolio_assets pa
            INNER JOIN assets a ON pa.asset_id = a.id
            WHERE pa.user_id = $1 AND a.is_active = true
            ORDER BY pa.created_at DESC
            "#,
        )
        .bind(user_id)
        .fetch_all(db.inner())
        .await
        .map_err(AppError::Database)?;

        Ok(assets)
    }

    /// Get all assets for a user (basic info only)
    pub async fn find_by_user_id(user_id: Uuid) -> Result<Vec<UserAsset>> {
        let db = DatabasePool::get();
        
        let assets = sqlx::query_as::<_, UserAsset>(
            r#"
            SELECT id, user_id, asset_id, quantity, average_price, 
                   (quantity * average_price) as total_invested, created_at, updated_at
            FROM portfolio_assets
            WHERE user_id = $1
            ORDER BY created_at DESC
            "#,
        )
        .bind(user_id)
        .fetch_all(db.inner())
        .await
        .map_err(AppError::Database)?;

        Ok(assets)
    }

    /// Create a new asset for user
    pub async fn create(user_id: Uuid, request: CreateUserAssetRequest, asset_info: &Asset) -> Result<UserAsset> {
        let db = DatabasePool::get();
        
        let total_invested = request.quantity * request.average_price;
        
        let asset = sqlx::query_as::<_, UserAsset>(
            r#"
            INSERT INTO portfolio_assets (user_id, asset_id, name, ticker, quantity, average_price, pyth_feed_id)
            VALUES ($1, $2, $3, $4, $5, $6, $7)
            RETURNING id, user_id, asset_id, quantity, average_price, 
                      (quantity * average_price) as total_invested, created_at, updated_at
            "#,
        )
        .bind(user_id)
        .bind(request.asset_id)
        .bind(&asset_info.base) // name
        .bind(&asset_info.display_symbol.as_ref().unwrap_or(&format!("{}/{}", asset_info.base, asset_info.quote_currency))) // ticker
        .bind(request.quantity)
        .bind(request.average_price)
        .bind(&asset_info.price_feed_id) // pyth_feed_id
        .fetch_one(db.inner())
        .await
        .map_err(AppError::Database)?;

        Ok(asset)
    }

    /// Find asset by ID and user ID (for security)
    pub async fn find_by_id_and_user(portfolio_asset_id: Uuid, user_id: Uuid) -> Result<Option<UserAsset>> {
        let db = DatabasePool::get();
        
        let asset = sqlx::query_as::<_, UserAsset>(
            r#"
            SELECT id, user_id, asset_id, quantity, average_price, 
                   (quantity * average_price) as total_invested, created_at, updated_at
            FROM portfolio_assets
            WHERE id = $1 AND user_id = $2
            "#,
        )
        .bind(portfolio_asset_id)
        .bind(user_id)
        .fetch_optional(db.inner())
        .await
        .map_err(AppError::Database)?;

        Ok(asset)
    }

    /// Update an asset
    pub async fn update(portfolio_asset_id: Uuid, user_id: Uuid, request: UpdateUserAssetRequest) -> Result<UserAsset> {
        let db = DatabasePool::get();
        
        // Build dynamic query based on provided fields
        let mut query_parts = Vec::new();
        let mut param_count = 3; // Starting from $3 (portfolio_asset_id is $1, user_id is $2)
        
        if request.quantity.is_some() {
            query_parts.push(format!("quantity = ${}", param_count));
            param_count += 1;
        }
        if request.average_price.is_some() {
            query_parts.push(format!("average_price = ${}", param_count));
            param_count += 1;
        }
        
        if query_parts.is_empty() {
            return Err(AppError::BadRequest { message: "No fields to update".to_string() });
        }
        
        query_parts.push("updated_at = NOW()".to_string());
        let set_clause = query_parts.join(", ");
        
        let query_str = format!(
            r#"
            UPDATE portfolio_assets
            SET {}
            WHERE id = $1 AND user_id = $2
            RETURNING id, user_id, asset_id, quantity, average_price, 
                      (quantity * average_price) as total_invested, created_at, updated_at
            "#,
            set_clause
        );

        let mut query = sqlx::query_as::<_, UserAsset>(&query_str)
            .bind(portfolio_asset_id)
            .bind(user_id);

        if let Some(quantity) = request.quantity {
            query = query.bind(quantity);
        }
        if let Some(average_price) = request.average_price {
            query = query.bind(average_price);
        }

        let asset = query
            .fetch_one(db.inner())
            .await
            .map_err(|err| {
                if err.as_database_error()
                    .map(|e| e.code())
                    .flatten()
                    .map(|code| code == "23514") // CHECK constraint violation
                    .unwrap_or(false)
                {
                    AppError::BadRequest { message: "Quantity and price must be greater than 0".to_string() }
                } else {
                    AppError::Database(err)
                }
            })?;

        Ok(asset)
    }

    /// Delete an asset
    pub async fn delete(portfolio_asset_id: Uuid, user_id: Uuid) -> Result<()> {
        let db = DatabasePool::get();
        
        let result = sqlx::query(
            "DELETE FROM portfolio_assets WHERE id = $1 AND user_id = $2",
        )
        .bind(portfolio_asset_id)
        .bind(user_id)
        .execute(db.inner())
        .await
        .map_err(AppError::Database)?;

        if result.rows_affected() == 0 {
            return Err(AppError::NotFound);
        }

        Ok(())
    }

    /// Get portfolio summary for user
    pub async fn get_portfolio_summary(user_id: Uuid) -> Result<PortfolioSummary> {
        let db = DatabasePool::get();
        
        let summary = sqlx::query_as::<_, PortfolioSummary>(
            r#"
            SELECT 
                COUNT(*)::INTEGER as asset_count,
                COALESCE(SUM(quantity * average_price), 0) as total_invested
            FROM portfolio_assets
            WHERE user_id = $1
            "#,
        )
        .bind(user_id)
        .fetch_one(db.inner())
        .await
        .map_err(AppError::Database)?;

        Ok(summary)
    }
}

#[derive(Debug, Clone, sqlx::FromRow)]
pub struct PortfolioSummary {
    pub asset_count: i32,
    pub total_invested: Decimal,
}

impl AssetRepository {
    /// Get all users who have portfolio assets (for snapshot creation)
    pub async fn get_users_with_assets(db: &sqlx::PgPool) -> Result<Vec<Uuid>> {
        let user_ids = sqlx::query_scalar::<_, Uuid>(
            "SELECT DISTINCT user_id FROM portfolio_assets ORDER BY user_id"
        )
        .fetch_all(db)
        .await
        .map_err(AppError::Database)?;
        
        Ok(user_ids)
    }
}