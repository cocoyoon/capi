//! Transaction models with zero-cost abstractions

use serde::{Deserialize, Serialize};
use sqlx::FromRow;
use chrono::{DateTime, Utc};
use uuid::Uuid;
use rust_decimal::Decimal;

/// Transaction domain model - represents buy/sell transactions
#[derive(Debug, Clone, Serialize, Deserialize, FromRow)]
pub struct Transaction {
    pub id: Uuid,
    pub user_id: Uuid,
    pub asset_id: Uuid,
    pub transaction_type: TransactionType,
    pub quantity: Decimal,
    pub price: Decimal,              // Price per unit at time of transaction
    pub total_amount: Decimal,       // quantity * price
    pub transaction_date: DateTime<Utc>,
    pub notes: Option<String>,
    pub created_at: DateTime<Utc>,
}

/// Transaction type enum
#[derive(Debug, Clone, Copy, Serialize, Deserialize, sqlx::Type)]
#[serde(rename_all = "UPPERCASE")]
#[sqlx(type_name = "text")]
pub enum TransactionType {
    #[serde(rename = "BUY")]
    Buy,
    #[serde(rename = "SELL")]
    Sell,
}

/// Transaction response DTO
#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct TransactionResponse {
    pub id: Uuid,
    pub transaction_type: TransactionType,
    pub quantity: Decimal,
    pub price: Decimal,
    pub total_amount: Decimal,
    pub transaction_date: DateTime<Utc>,
    pub notes: Option<String>,
    pub asset_info: crate::models::asset::Asset,
}

/// Create transaction request
#[derive(Debug, Clone, Deserialize)]
pub struct CreateTransactionRequest {
    pub asset_id: Uuid,
    pub transaction_type: TransactionType,
    pub quantity: Decimal,
    pub price: Decimal,
    pub transaction_date: Option<DateTime<Utc>>, // Optional, defaults to now
    pub notes: Option<String>,
}

/// Transaction filters for queries
#[derive(Debug, Clone, Deserialize)]
pub struct TransactionFilters {
    pub asset_id: Option<Uuid>,
    pub transaction_type: Option<TransactionType>,
    pub start_date: Option<DateTime<Utc>>,
    pub end_date: Option<DateTime<Utc>>,
    pub limit: Option<usize>,
    pub offset: Option<usize>,
}

impl Transaction {
    /// Convert to response DTO with asset info
    pub fn to_response(self, asset_info: crate::models::asset::Asset) -> TransactionResponse {
        TransactionResponse {
            id: self.id,
            transaction_type: self.transaction_type,
            quantity: self.quantity,
            price: self.price,
            total_amount: self.total_amount,
            transaction_date: self.transaction_date,
            notes: self.notes,
            asset_info,
        }
    }

    /// Check if transaction is a buy
    #[inline(always)]
    pub fn is_buy(&self) -> bool {
        matches!(self.transaction_type, TransactionType::Buy)
    }

    /// Check if transaction is a sell
    #[inline(always)]
    pub fn is_sell(&self) -> bool {
        matches!(self.transaction_type, TransactionType::Sell)
    }
}

impl CreateTransactionRequest {
    /// Validate create request
    pub fn validate(&self) -> Result<(), Box<dyn std::error::Error>> {
        if self.quantity <= Decimal::ZERO {
            return Err("Quantity must be greater than zero".into());
        }
        if self.price <= Decimal::ZERO {
            return Err("Price must be greater than zero".into());
        }
        Ok(())
    }

    /// Calculate total transaction amount
    #[inline(always)]
    pub fn total_amount(&self) -> Decimal {
        self.quantity * self.price
    }

    /// Get transaction date or default to now
    #[inline(always)]
    pub fn transaction_date_or_now(&self) -> DateTime<Utc> {
        self.transaction_date.unwrap_or_else(chrono::Utc::now)
    }
}

impl std::fmt::Display for TransactionType {
    fn fmt(&self, f: &mut std::fmt::Formatter<'_>) -> std::fmt::Result {
        match self {
            TransactionType::Buy => write!(f, "BUY"),
            TransactionType::Sell => write!(f, "SELL"),
        }
    }
}

impl std::str::FromStr for TransactionType {
    type Err = String;

    fn from_str(s: &str) -> Result<Self, Self::Err> {
        match s.to_uppercase().as_str() {
            "BUY" => Ok(TransactionType::Buy),
            "SELL" => Ok(TransactionType::Sell),
            _ => Err(format!("Invalid transaction type: {}", s)),
        }
    }
}