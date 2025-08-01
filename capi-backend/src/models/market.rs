//! Market data models with zero-cost abstractions

use serde::{Deserialize, Serialize};
use sqlx::types::chrono::{DateTime, Utc};
use crate::utils::{types::Ticker, Decimal};
use std::collections::HashMap;

/// Market data domain model with optimized storage
#[derive(Debug, Clone, Serialize, Deserialize, sqlx::FromRow)]
pub struct MarketData {
    pub id: i32,
    pub ticker: String,
    pub current_price: Decimal,
    pub change_24h: Option<Decimal>,
    pub volume_24h: Option<Decimal>,
    pub market_cap: Option<Decimal>,
    pub last_updated: DateTime<Utc>,
}

/// Pyth Network price data structure
#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct PythPriceData {
    pub id: String,
    pub price: PythPrice,
    pub ema_price: PythPrice,
}

/// Pyth price structure with confidence
#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct PythPrice {
    pub price: String,
    pub conf: String,
    pub expo: i32,
    pub publish_time: i64,
}

/// Price update for real-time streaming
#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct PriceUpdate {
    pub ticker: Ticker,
    pub price: Decimal,
    pub timestamp: DateTime<Utc>,
    pub confidence: Option<Decimal>,
}

/// Bulk price response from market data API
#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct PriceResponse {
    pub prices: HashMap<String, MarketData>,
}

/// Price request for batch queries
#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct PriceRequest {
    pub tickers: Vec<String>,
}

/// Market data query parameters
#[derive(Debug, Clone, Deserialize)]
pub struct MarketQuery {
    pub tickers: Option<String>, // Comma-separated ticker list
    pub limit: Option<usize>,
}

impl MarketData {
    /// Zero-cost ticker conversion
    #[inline(always)]
    pub fn ticker_atom(&self) -> Ticker {
        Ticker::from(&self.ticker)
    }

    /// Check if price data is stale (older than 5 minutes)
    #[inline(always)]
    pub fn is_stale(&self) -> bool {
        let now = Utc::now();
        let threshold = chrono::Duration::minutes(5);
        now.signed_duration_since(self.last_updated) > threshold
    }

    /// Calculate age in seconds
    #[inline(always)]
    pub fn age_seconds(&self) -> i64 {
        let now = Utc::now();
        now.signed_duration_since(self.last_updated).num_seconds()
    }

    /// Check if price increased in 24h
    #[inline(always)]
    pub fn is_price_up(&self) -> bool {
        self.change_24h.map_or(false, |change| change > Decimal::ZERO)
    }

    /// Get absolute change percentage
    #[inline(always)]
    pub fn abs_change_percent(&self) -> Decimal {
        self.change_24h.map_or(Decimal::ZERO, |change| change.abs())
    }
}

impl PythPriceData {
    /// Convert Pyth price to decimal with zero-cost calculation
    #[inline(always)]
    pub fn to_decimal(&self) -> crate::utils::Result<Decimal> {
        let price_str = &self.price.price;
        let expo = self.price.expo;
        
        let price_int: i64 = price_str.parse()
            .map_err(|_| crate::price_feed_error!("Invalid price format"))?;
        
        let decimal_price = Decimal::from(price_int);
        let scale_factor = Decimal::from(10_i64.pow(expo.unsigned_abs()));
        
        let result = if expo < 0 {
            decimal_price / scale_factor
        } else {
            decimal_price * scale_factor
        };
        
        Ok(result)
    }

    /// Get confidence as decimal
    #[inline(always)]
    pub fn confidence_decimal(&self) -> crate::utils::Result<Decimal> {
        let conf_str = &self.price.conf;
        let expo = self.price.expo;
        
        let conf_int: i64 = conf_str.parse()
            .map_err(|_| crate::price_feed_error!("Invalid confidence format"))?;
        
        let decimal_conf = Decimal::from(conf_int);
        let scale_factor = Decimal::from(10_i64.pow(expo.unsigned_abs()));
        
        let result = if expo < 0 {
            decimal_conf / scale_factor
        } else {
            decimal_conf * scale_factor
        };
        
        Ok(result)
    }

    /// Convert to PriceUpdate
    #[inline(always)]
    pub fn to_price_update(&self, ticker: &str) -> crate::utils::Result<PriceUpdate> {
        let price = self.to_decimal()?;
        let confidence = self.confidence_decimal().ok();
        let timestamp = DateTime::from_timestamp(self.price.publish_time, 0)
            .unwrap_or_else(Utc::now);

        Ok(PriceUpdate {
            ticker: Ticker::from(ticker),
            price,
            timestamp,
            confidence,
        })
    }
}

impl PriceUpdate {
    /// Create new price update
    #[inline(always)]
    pub fn new(ticker: &str, price: Decimal) -> Self {
        Self {
            ticker: Ticker::from(ticker),
            price,
            timestamp: Utc::now(),
            confidence: None,
        }
    }

    /// Create with confidence
    #[inline(always)]
    pub fn with_confidence(ticker: &str, price: Decimal, confidence: Decimal) -> Self {
        Self {
            ticker: Ticker::from(ticker),
            price,
            timestamp: Utc::now(),
            confidence: Some(confidence),
        }
    }

    /// Convert to MarketData
    #[inline(always)]
    pub fn to_market_data(&self, id: i32) -> MarketData {
        MarketData {
            id,
            ticker: self.ticker.to_string(),
            current_price: self.price,
            change_24h: None, // Will be calculated separately
            volume_24h: None,
            market_cap: None,
            last_updated: self.timestamp,
        }
    }
}

impl MarketQuery {
    /// Parse tickers from comma-separated string
    pub fn parse_tickers(&self) -> Vec<String> {
        self.tickers
            .as_ref()
            .map(|s| s.split(',').map(|t| t.trim().to_uppercase()).collect())
            .unwrap_or_default()
    }

    /// Get validated limit
    #[inline(always)]
    pub fn validated_limit(&self) -> usize {
        self.limit.unwrap_or(20).min(100).max(1)
    }
}

impl PriceRequest {
    /// Create new price request
    #[inline(always)]
    pub fn new(tickers: Vec<String>) -> Self {
        Self { tickers }
    }

    /// Validate tickers
    pub fn validate(&self) -> crate::utils::Result<()> {
        if self.tickers.is_empty() {
            return Err(crate::validation_error!("At least one ticker required"));
        }

        if self.tickers.len() > 100 {
            return Err(crate::validation_error!("Too many tickers (max 100)"));
        }

        for ticker in &self.tickers {
            if !crate::utils::validate_ticker(ticker) {
                return Err(crate::validation_error!(
                    format!("Invalid ticker: {}", ticker)
                ));
            }
        }

        Ok(())
    }
}