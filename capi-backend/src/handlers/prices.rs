//! Real-time price handlers with zero-cost abstractions

use axum::{extract::Query, Json};
use serde::{Deserialize, Serialize};
use std::collections::HashMap;
use crate::services::PythService;

/// Query parameters for price request
#[derive(Debug, Deserialize)]
pub struct PriceQuery {
    pub tickers: String, // "BTC,ETH,AAPL"
}

/// Query parameters for price request by feed IDs
#[derive(Debug, Deserialize)]
pub struct PriceFeedQuery {
    pub feed_ids: String, // "e62df6c8b4a85fe1a67db44dc12de5db330f7ac66b72dc658afedf0f4a415b43,..."
}

/// Response containing multiple asset prices
#[derive(Debug, Serialize)]
pub struct PriceResponse {
    pub prices: HashMap<String, PriceInfo>,
    pub timestamp: chrono::DateTime<chrono::Utc>,
}

/// Individual price information
#[derive(Debug, Serialize)]
pub struct PriceInfo {
    pub ticker: String,
    pub price: String,        // Decimal as string for iOS compatibility
    pub timestamp: chrono::DateTime<chrono::Utc>,
    pub confidence: Option<String>,
}

/// Public real-time price endpoint (no authentication required)
/// 
/// # Example
/// GET /api/prices?tickers=BTC,ETH,AAPL
pub async fn get_prices(Query(params): Query<PriceQuery>) -> Json<PriceResponse> {
    tracing::info!("Fetching prices for tickers: {}", params.tickers);
    
    let pyth_service = PythService::new();
    
    // Parse comma-separated tickers
    let tickers: Vec<String> = params.tickers
        .split(',')
        .map(|s| s.trim().to_uppercase())
        .filter(|s| !s.is_empty())
        .collect();
    
    if tickers.is_empty() {
        tracing::warn!("Empty tickers list");
        return Json(PriceResponse {
            prices: HashMap::new(),
            timestamp: chrono::Utc::now(),
        });
    }
    
    if tickers.len() > 50 {
        tracing::warn!("Too many tickers requested: {}", tickers.len());
        return Json(PriceResponse {
            prices: HashMap::new(),
            timestamp: chrono::Utc::now(),
        });
    }
    
    // Get real-time prices from Pyth Network
    let price_updates = match pyth_service.get_latest_prices(&tickers).await {
        Ok(updates) => updates,
        Err(e) => {
            tracing::error!("Failed to fetch prices: {}", e);
            return Json(PriceResponse {
                prices: HashMap::new(),
                timestamp: chrono::Utc::now(),
            });
        }
    };
    
    // Convert to response format
    let mut prices = HashMap::with_capacity(price_updates.len());
    for update in price_updates {
        prices.insert(
            update.ticker.to_string(),
            PriceInfo {
                ticker: update.ticker.to_string(),
                price: update.price.to_string(),
                timestamp: update.timestamp,
                confidence: update.confidence.map(|c| c.to_string()),
            }
        );
    }
    
    tracing::info!("Successfully fetched {} prices", prices.len());
    
    Json(PriceResponse {
        prices,
        timestamp: chrono::Utc::now(),
    })
}

/// Get prices by Pyth price feed IDs (user-centric approach)
/// 
/// # Example
/// GET /api/prices/feeds?feed_ids=e62df6c8b4a85fe1a67db44dc12de5db330f7ac66b72dc658afedf0f4a415b43,ff61491a931112ddf1bd8147cd1b641375f79f5825126d665480874634fd0ace
pub async fn get_prices_by_feed_ids(Query(params): Query<PriceFeedQuery>) -> Json<PriceFeedResponse> {
    tracing::info!("Fetching prices for feed IDs: {}", params.feed_ids);
    
    let pyth_service = PythService::new();
    
    // Parse comma-separated feed IDs
    let feed_ids: Vec<String> = params.feed_ids
        .split(',')
        .map(|s| s.trim().to_string())
        .filter(|s| !s.is_empty())
        .collect();
    
    if feed_ids.is_empty() {
        tracing::warn!("Empty feed IDs list");
        return Json(PriceFeedResponse {
            prices: HashMap::new(),
            timestamp: chrono::Utc::now(),
        });
    }
    
    if feed_ids.len() > 100 {
        tracing::warn!("Too many feed IDs requested: {}", feed_ids.len());
        return Json(PriceFeedResponse {
            prices: HashMap::new(),
            timestamp: chrono::Utc::now(),
        });
    }
    
    // Get real-time prices from Pyth Network using feed IDs directly
    let price_updates = match pyth_service.get_latest_prices_by_feed_ids(&feed_ids).await {
        Ok(updates) => updates,
        Err(e) => {
            tracing::error!("Failed to fetch prices by feed IDs: {}", e);
            return Json(PriceFeedResponse {
                prices: HashMap::new(),
                timestamp: chrono::Utc::now(),
            });
        }
    };
    
    // Convert to response format
    let mut prices = HashMap::with_capacity(price_updates.len());
    for update in price_updates {
        prices.insert(
            update.feed_id.clone(),
            PriceFeedInfo {
                feed_id: update.feed_id,
                price: update.price.to_string(),
                timestamp: update.timestamp,
                confidence: update.confidence.map(|c| c.to_string()),
            }
        );
    }
    
    tracing::info!("Successfully fetched {} prices by feed IDs", prices.len());
    
    Json(PriceFeedResponse {
        prices,
        timestamp: chrono::Utc::now(),
    })
}

/// Response for price feed ID queries
#[derive(Debug, Serialize)]
pub struct PriceFeedResponse {
    pub prices: HashMap<String, PriceFeedInfo>,
    pub timestamp: chrono::DateTime<chrono::Utc>,
}

/// Individual price information by feed ID
#[derive(Debug, Serialize)]
pub struct PriceFeedInfo {
    pub feed_id: String,
    pub price: String,        // Decimal as string for iOS compatibility
    pub timestamp: chrono::DateTime<chrono::Utc>,
    pub confidence: Option<String>,
}

/// Get list of supported tickers
/// 
/// # Example  
/// GET /api/prices/supported
pub async fn get_supported_tickers() -> Json<SupportedTickersResponse> {
    let pyth_service = PythService::new();
    let tickers = pyth_service.supported_tickers();
    
    let count = tickers.len();
    Json(SupportedTickersResponse {
        tickers,
        count,
    })
}

/// Response for supported tickers
#[derive(Debug, Serialize)]
pub struct SupportedTickersResponse {
    pub tickers: Vec<String>,
    pub count: usize,
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn test_price_query_parsing() {
        let query = PriceQuery {
            tickers: "BTC,ETH,AAPL".to_string(),
        };
        
        let tickers: Vec<String> = query.tickers
            .split(',')
            .map(|s| s.trim().to_uppercase())
            .collect();
        
        assert_eq!(tickers, vec!["BTC", "ETH", "AAPL"]);
    }
    
    #[test]
    fn test_empty_tickers() {
        let query = PriceQuery {
            tickers: "".to_string(),
        };
        
        let tickers: Vec<String> = query.tickers
            .split(',')
            .map(|s| s.trim().to_uppercase())
            .filter(|s| !s.is_empty())
            .collect();
        
        assert!(tickers.is_empty());
    }
}