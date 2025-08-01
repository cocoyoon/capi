//! Portfolio models with zero-cost aggregations

use serde::{Deserialize, Serialize};
use sqlx::FromRow;
use chrono::{DateTime, Utc};
use uuid::Uuid;
use rust_decimal::Decimal;

/// User asset holdings domain model - represents user's portfolio entry for an asset
#[derive(Debug, Clone, Serialize, Deserialize, FromRow)]
pub struct UserAsset {
    pub id: Uuid,
    pub user_id: Uuid,
    pub asset_id: Uuid,
    pub quantity: Decimal,          // Amount of asset owned
    pub average_price: Decimal,     // Average purchase price
    pub total_invested: Decimal,    // Total amount invested
    pub created_at: DateTime<Utc>,
    pub updated_at: DateTime<Utc>,
}

/// User asset with current market data (zero-cost extension)
#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct UserAssetWithPrice {
    #[serde(flatten)]
    pub user_asset: UserAsset,
    pub current_price: Decimal,
    pub total_value: Decimal,       // quantity * current_price
    pub profit_loss: Decimal,       // total_value - total_invested
    pub profit_loss_percent: Decimal, // (profit_loss / total_invested) * 100
    pub asset_info: crate::models::asset::Asset, // Asset metadata
}

/// Portfolio summary with aggregated data
#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct PortfolioSummary {
    pub total_value: Decimal,
    pub total_invested: Decimal,
    pub profit_loss: Decimal,
    pub profit_loss_percent: Decimal,
    pub asset_count: usize,
    pub last_updated: DateTime<Utc>,
}

/// Create user asset request
#[derive(Debug, Clone, Deserialize)]
pub struct CreateUserAssetRequest {
    pub asset_id: Uuid,
    pub quantity: Decimal,
    pub average_price: Decimal,
}

/// Update user asset request
#[derive(Debug, Clone, Deserialize)]
pub struct UpdateUserAssetRequest {
    pub quantity: Option<Decimal>,
    pub average_price: Option<Decimal>,
}

impl UserAsset {
    /// Calculate total invested amount
    #[inline(always)]
    pub fn calculate_total_invested(&self) -> Decimal {
        self.quantity * self.average_price
    }

    /// Create user asset with current market data
    #[inline(always)]
    pub fn with_price_and_asset(
        self, 
        current_price: Decimal, 
        asset_info: crate::models::asset::Asset
    ) -> UserAssetWithPrice {
        let total_value = self.quantity * current_price;
        let profit_loss = total_value - self.total_invested;
        let profit_loss_percent = if self.total_invested > Decimal::ZERO {
            (profit_loss / self.total_invested) * Decimal::from(100)
        } else {
            Decimal::ZERO
        };

        UserAssetWithPrice {
            user_asset: self,
            current_price,
            total_value,
            profit_loss,
            profit_loss_percent,
            asset_info,
        }
    }
}

impl UserAssetWithPrice {
    /// Check if asset position is profitable
    #[inline(always)]
    pub fn is_profitable(&self) -> bool {
        self.profit_loss > Decimal::ZERO
    }

    /// Get formatted profit/loss percentage
    #[inline(always)]
    pub fn profit_loss_percent_formatted(&self) -> String {
        format!("{:.2}%", self.profit_loss_percent)
    }

    /// Get asset display name
    #[inline(always)]
    pub fn display_name(&self) -> String {
        self.asset_info.display_name()
    }
}

impl CreateUserAssetRequest {
    /// Validate create request
    pub fn validate(&self) -> Result<(), Box<dyn std::error::Error>> {
        if self.quantity <= Decimal::ZERO {
            return Err("Quantity must be greater than zero".into());
        }
        if self.average_price <= Decimal::ZERO {
            return Err("Average price must be greater than zero".into());
        }
        Ok(())
    }

    /// Calculate total investment
    #[inline(always)]
    pub fn total_investment(&self) -> Decimal {
        self.quantity * self.average_price
    }
}

