//! Asset models with zero-cost abstractions

use serde::{Deserialize, Serialize};
use sqlx::FromRow;
use chrono::{DateTime, Utc};
use uuid::Uuid;
use rust_decimal::Decimal;

/// Asset domain model - represents a tradable asset from Pyth Network
#[derive(Debug, Clone, Serialize, Deserialize, FromRow)]
pub struct Asset {
    pub id: Uuid,
    pub price_feed_id: String,         // Pyth price feed ID
    pub symbol: String,                // e.g., "Crypto.BTC/USD"
    pub base: String,                  // e.g., "BTC"
    pub quote_currency: String,        // e.g., "USD"
    pub asset_type: String,            // e.g., "Crypto", "Equity"
    pub description: Option<String>,
    pub display_symbol: Option<String>, // e.g., "BTC/USD"
    pub created_at: DateTime<Utc>,
    pub updated_at: DateTime<Utc>,
    pub is_active: bool,
}

/// Asset response DTO
#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct AssetResponse {
    pub id: Uuid,
    pub price_feed_id: String,
    pub symbol: String,
    pub base: String,
    pub quote_currency: String,
    pub asset_type: String,
    pub description: Option<String>,
    pub display_symbol: Option<String>,
}

/// Create asset request
#[derive(Debug, Clone, Deserialize)]
pub struct CreateAssetRequest {
    pub price_feed_id: String,
    pub symbol: String,
    pub base: String,
    pub quote_currency: String,
    pub asset_type: String,
    pub description: Option<String>,
    pub display_symbol: Option<String>,
}

/// Asset search filters
#[derive(Debug, Clone, Deserialize)]
pub struct AssetSearchFilters {
    pub asset_type: Option<String>,
    pub base: Option<String>,
    pub limit: Option<usize>,
}

impl Asset {
    /// Convert to response DTO
    pub fn to_response(self) -> AssetResponse {
        AssetResponse {
            id: self.id,
            price_feed_id: self.price_feed_id,
            symbol: self.symbol,
            base: self.base,
            quote_currency: self.quote_currency,
            asset_type: self.asset_type,
            description: self.description,
            display_symbol: self.display_symbol,
        }
    }

    /// Check if asset is cryptocurrency
    #[inline(always)]
    pub fn is_crypto(&self) -> bool {
        self.asset_type.to_lowercase() == "crypto"
    }

    /// Check if asset is equity/stock
    #[inline(always)]
    pub fn is_equity(&self) -> bool {
        self.asset_type.to_lowercase() == "equity"
    }

    /// Get formatted display symbol
    #[inline(always)]
    pub fn display_name(&self) -> String {
        self.display_symbol.clone()
            .unwrap_or_else(|| format!("{}/{}", self.base, self.quote_currency))
    }
}