//! Asset search and management handlers

use axum::{extract::Query, Json};
use serde::{Deserialize, Serialize};
use crate::services::PythService;

/// Query parameters for asset search
#[derive(Debug, Deserialize)]
pub struct AssetSearchQuery {
    pub query: String,
    pub asset_type: Option<String>, // "Crypto", "Equity", "FX", etc.
    pub limit: Option<usize>,
}

/// Asset search response
#[derive(Debug, Serialize)]
pub struct AssetSearchResponse {
    pub assets: Vec<AssetInfo>,
    pub total_count: usize,
    pub query: String,
}

/// Individual asset information from Pyth
#[derive(Debug, Serialize, Clone)]
pub struct AssetInfo {
    pub price_feed_id: String,
    pub symbol: String,
    pub base: String,
    pub quote_currency: String,
    pub asset_type: String,
    pub description: String,
    pub display_symbol: String,
}

/// Search for assets in Pyth Network price feeds
/// 
/// # Example
/// GET /api/assets/search?query=NVIDIA&asset_type=Equity&limit=10
pub async fn search_assets(Query(params): Query<AssetSearchQuery>) -> Json<AssetSearchResponse> {
    tracing::info!("Searching assets for query: {}", params.query);
    
    let pyth_service = PythService::new();
    
    // Search for assets matching the query
    let assets = match pyth_service.search_assets(&params.query, params.asset_type.as_deref(), params.limit.unwrap_or(20)).await {
        Ok(assets) => assets,
        Err(e) => {
            tracing::error!("Failed to search assets: {}", e);
            Vec::new()
        }
    };
    
    let total_count = assets.len();
    
    tracing::info!("Found {} assets for query: {}", total_count, params.query);
    
    Json(AssetSearchResponse {
        assets,
        total_count,
        query: params.query,
    })
}

/// Get supported asset types
/// 
/// # Example
/// GET /api/assets/types
pub async fn get_asset_types() -> Json<AssetTypesResponse> {
    let asset_types = vec![
        "Crypto".to_string(),
        "Equity".to_string(),
        "FX".to_string(),
        "Commodities".to_string(),
        "Crypto Redemption Rate".to_string(),
    ];
    
    Json(AssetTypesResponse {
        asset_types,
        count: 5,
    })
}

/// Response for supported asset types
#[derive(Debug, Serialize)]
pub struct AssetTypesResponse {
    pub asset_types: Vec<String>,
    pub count: usize,
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn test_asset_search_query_parsing() {
        let query = AssetSearchQuery {
            query: "NVIDIA".to_string(),
            asset_type: Some("Equity".to_string()),
            limit: Some(10),
        };
        
        assert_eq!(query.query, "NVIDIA");
        assert_eq!(query.asset_type, Some("Equity".to_string()));
        assert_eq!(query.limit, Some(10));
    }
}