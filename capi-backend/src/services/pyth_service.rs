//! Pyth Network price feed service

use reqwest::Client;
use rust_decimal::Decimal;
use serde::{Deserialize, Serialize};

#[derive(Debug, Clone, Serialize)]
pub struct PriceUpdate {
    pub ticker: String,
    pub price: Decimal,
    pub timestamp: chrono::DateTime<chrono::Utc>,
    pub confidence: Option<Decimal>,
}

/// Price update with feed ID (for direct feed ID queries)
#[derive(Debug, Clone, Serialize)]
pub struct PriceFeedUpdate {
    pub feed_id: String,
    pub price: Decimal,
    pub timestamp: chrono::DateTime<chrono::Utc>,
    pub confidence: Option<Decimal>,
}

#[derive(Debug, Deserialize)]
struct PythResponse {
    parsed: Vec<PythParsedData>,
}

#[derive(Debug, Deserialize)]
struct PythParsedData {
    id: String,
    price: PythPrice,
}

#[derive(Debug, Deserialize)]
struct PythPrice {
    price: String,
    conf: String,
    expo: i32,
    publish_time: i64,
}

pub struct PythService {
    client: Client,
    base_url: String,
}

/// Price feed information from Pyth API (price_feeds endpoint)
#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct PythFeedInfo {
    pub id: String,
    pub attributes: PythFeedAttributes,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct PythFeedAttributes {
    pub asset_type: String,
    pub base: String,
    #[serde(default)]
    pub description: Option<String>,
    pub display_symbol: String,
    #[serde(default)]
    pub generic_symbol: Option<String>,
    pub quote_currency: String,
    pub symbol: String,
}

/// Asset search information from Pyth API (legacy)
#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct PriceFeedInfo {
    pub id: String,
    pub attributes: PriceFeedAttributes,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct PriceFeedAttributes {
    pub symbol: String,
    pub asset_type: String,
    pub base: String,
    pub quote_currency: String,
    pub description: Option<String>,
    pub display_symbol: Option<String>,
}

impl PythService {
    pub fn new() -> Self {
        let config = crate::config::Config::get();
        Self {
            client: Client::new(),
            base_url: config.pyth_hermes_url.clone(),
        }
    }

    pub fn init() -> Result<(), Box<dyn std::error::Error>> {
        // Pre-initialize HTTP client
        Ok(())
    }

    pub async fn get_latest_prices(&self, tickers: &[String]) -> Result<Vec<PriceUpdate>, Box<dyn std::error::Error>> {
        let mut updates = Vec::new();
        
        // Get price feed IDs for the requested tickers
        let feed_ids = self.get_feed_ids_for_tickers(tickers).await?;
        
        if feed_ids.is_empty() {
            tracing::warn!("No price feed IDs found for tickers: {:?}", tickers);
            return Ok(updates);
        }
        
        // Build Pyth Hermes API URL with proper format (URL encoded)
        let mut url = format!("{}/v2/updates/price/latest?", self.base_url);
        for (i, feed_id) in feed_ids.iter().enumerate() {
            if i > 0 {
                url.push('&');
            }
            url.push_str(&format!("ids%5B%5D={}", feed_id));
        }
        url.push_str("&parsed=true");
        
        tracing::debug!("Fetching prices from Pyth: {}", url);
        
        // Make HTTP request to Pyth Hermes API
        let response = self.client
            .get(&url)
            .header("accept", "application/json")
            .send()
            .await?;
            
        if !response.status().is_success() {
            return Err(format!("Pyth API error: {}", response.status()).into());
        }
        
        let pyth_response: PythResponse = response.json().await?;
        
        // Convert Pyth response to our format
        // Note: For ticker-based queries, we'll use the base symbol from the original search
        for (i, parsed_data) in pyth_response.parsed.iter().enumerate() {
            let price_str = &parsed_data.price.price;
            let conf_str = &parsed_data.price.conf;
            
            tracing::debug!("Raw Pyth data for feed {}: price={}, expo={}, conf={}", 
                           parsed_data.id, price_str, parsed_data.price.expo, conf_str);
            
            // Parse price with proper decimal scaling
            let price = self.parse_pyth_price(price_str, parsed_data.price.expo)?;
            let confidence = self.parse_pyth_price(conf_str, parsed_data.price.expo).ok();
            
            tracing::debug!("Parsed price for feed {}: ${}", parsed_data.id, price);
            
            let timestamp = chrono::DateTime::from_timestamp(parsed_data.price.publish_time, 0)
                .unwrap_or_else(chrono::Utc::now);
            
            // Use the original ticker from the request (if available)
            let ticker = if i < tickers.len() {
                tickers[i].clone()
            } else {
                // Fallback: use feed ID as ticker
                parsed_data.id.clone()
            };
            
            updates.push(PriceUpdate {
                ticker,
                price,
                timestamp,
                confidence,
            });
        }
        
        tracing::info!("Fetched {} real-time prices from Pyth Network", updates.len());
        Ok(updates)
    }

    /// Get latest prices directly by Pyth feed IDs (user-centric approach)
    pub async fn get_latest_prices_by_feed_ids(&self, feed_ids: &[String]) -> Result<Vec<PriceFeedUpdate>, Box<dyn std::error::Error>> {
        let mut updates = Vec::new();
        
        if feed_ids.is_empty() {
            tracing::warn!("No feed IDs provided");
            return Ok(updates);
        }
        
        // Build Pyth Hermes API URL with proper format (URL encoded)
        let mut url = format!("{}/v2/updates/price/latest?", self.base_url);
        for (i, feed_id) in feed_ids.iter().enumerate() {
            if i > 0 {
                url.push('&');
            }
            url.push_str(&format!("ids%5B%5D={}", feed_id));
        }
        url.push_str("&parsed=true");
        
        tracing::debug!("Fetching prices by feed IDs from Pyth: {}", url);
        
        // Make HTTP request to Pyth Hermes API
        let response = self.client
            .get(&url)
            .header("accept", "application/json")
            .send()
            .await?;
            
        if !response.status().is_success() {
            return Err(format!("Pyth API error: {}", response.status()).into());
        }
        
        let pyth_response: PythResponse = response.json().await?;
        
        // Convert Pyth response to our format (without ticker mapping)
        for parsed_data in pyth_response.parsed {
            let price_str = &parsed_data.price.price;
            let conf_str = &parsed_data.price.conf;
            
            // Parse price with proper decimal scaling
            let price = self.parse_pyth_price(price_str, parsed_data.price.expo)?;
            let confidence = self.parse_pyth_price(conf_str, parsed_data.price.expo).ok();
            
            let timestamp = chrono::DateTime::from_timestamp(parsed_data.price.publish_time, 0)
                .unwrap_or_else(chrono::Utc::now);
            
            updates.push(PriceFeedUpdate {
                feed_id: parsed_data.id,
                price,
                timestamp,
                confidence,
            });
        }
        
        tracing::info!("Fetched {} real-time prices by feed IDs from Pyth Network", updates.len());
        Ok(updates)
    }

    /// Get supported tickers (now dynamic, fetched from Pyth)
    /// Note: This will be deprecated in favor of asset search
    pub fn supported_tickers(&self) -> Vec<String> {
        // Return a note that this endpoint will be deprecated
        vec![
            "DEPRECATED: Use /api/assets/search instead for dynamic asset discovery".to_string(),
        ]
    }

    /// Get Pyth price feed IDs for given tickers using official Pyth API
    async fn get_feed_ids_for_tickers(&self, tickers: &[String]) -> Result<Vec<String>, Box<dyn std::error::Error>> {
        let mut feed_ids = Vec::new();
        
        // For each ticker, query Pyth's official price_feeds endpoint
        for ticker in tickers {
            let feed_id = self.get_best_feed_id_for_ticker(ticker).await?;
            feed_ids.push(feed_id);
        }
        
        Ok(feed_ids)
    }

    /// Get the best feed ID for a ticker using Pyth's price_feeds API
    pub async fn get_best_feed_id_for_ticker(&self, ticker: &str) -> Result<String, Box<dyn std::error::Error>> {
        // Determine asset type and preferred quote currency
        let (asset_type, preferred_quote) = self.get_asset_preferences(ticker);
        
        let url = format!(
            "https://hermes.pyth.network/v2/price_feeds?query={}&asset_type={}",
            ticker.to_lowercase(),
            asset_type
        );
        
        tracing::debug!("Fetching feed IDs from: {}", url);
        
        let response = self.client.get(&url).send().await?;
        if !response.status().is_success() {
            return Err(format!("Pyth API error: {}", response.status()).into());
        }
        
        let feeds: Vec<PythFeedInfo> = response.json().await?;
        
        if feeds.is_empty() {
            return Err(format!("No price feeds found for ticker: {}", ticker).into());
        }
        
        // Select the best feed based on preferences
        let best_feed = self.select_best_feed(&feeds, &preferred_quote)?;
        
        tracing::info!("Selected feed for {}: {} ({})", 
                      ticker, best_feed.id, best_feed.attributes.display_symbol);
        
        Ok(best_feed.id.clone())
    }

    /// Get asset type and preferred quote currency for a ticker
    fn get_asset_preferences(&self, ticker: &str) -> (&str, &str) {
        match ticker.to_uppercase().as_str() {
            // Crypto assets - prefer USDT pairs for stability
            "BTC" | "BITCOIN" | "ETH" | "ETHEREUM" | "SOL" | "SOLANA" | 
            "ADA" | "CARDANO" | "DOT" | "POLKADOT" | "MATIC" | "POLYGON" |
            "AVAX" | "AVALANCHE" | "LINK" | "CHAINLINK" | "UNI" | "UNISWAP" => {
                ("crypto", "USDT")
            }
            // Stock assets - use USD
            _ => ("equity", "USD")
        }
    }

    /// Select the best feed from available options
    fn select_best_feed<'a>(&self, feeds: &'a [PythFeedInfo], preferred_quote: &str) -> Result<&'a PythFeedInfo, Box<dyn std::error::Error>> {
        // Priority order:
        // 1. Exact quote currency match
        // 2. USD if preferred was USDT (fallback)
        // 3. USDT if preferred was USD (fallback)
        // 4. First available

        // First try exact match
        if let Some(feed) = feeds.iter().find(|f| f.attributes.quote_currency == preferred_quote) {
            return Ok(feed);
        }

        // Fallback logic
        if preferred_quote == "USDT" {
            if let Some(feed) = feeds.iter().find(|f| f.attributes.quote_currency == "USD") {
                return Ok(feed);
            }
        } else if preferred_quote == "USD" {
            if let Some(feed) = feeds.iter().find(|f| f.attributes.quote_currency == "USDT") {
                return Ok(feed);
            }
        }

        // Return first available
        feeds.first().ok_or("No valid feeds available".into())
    }

    /// Parse Pyth price string with exponential scaling
    fn parse_pyth_price(&self, price_str: &str, expo: i32) -> Result<Decimal, Box<dyn std::error::Error>> {
        let raw_price: i64 = price_str.parse()?;
        
        // Apply exponential scaling: price = raw_price * 10^expo
        // For negative expo (common case): price = raw_price / 10^|expo|
        let price_decimal = Decimal::from(raw_price);
        
        if expo == 0 {
            return Ok(price_decimal);
        }
        
        let scale_factor = Decimal::from(10_u64.pow(expo.unsigned_abs()));
        
        let scaled_price = if expo > 0 {
            price_decimal * scale_factor
        } else {
            price_decimal / scale_factor
        };
        
        tracing::debug!("Price parsing: raw={}, expo={}, scale_factor={}, result={}", 
                       raw_price, expo, scale_factor, scaled_price);
        
        Ok(scaled_price)
    }

    /// Search for assets in Pyth Network price feeds
    pub async fn search_assets(
        &self, 
        query: &str, 
        asset_type_filter: Option<&str>, 
        limit: usize
    ) -> Result<Vec<crate::handlers::assets::AssetInfo>, Box<dyn std::error::Error>> {
        tracing::debug!("Searching assets with query: {}, type: {:?}, limit: {}", query, asset_type_filter, limit);
        
        // Get all price feeds from Pyth
        let url = format!("{}/v2/price_feeds", self.base_url);
        let response = self.client
            .get(&url)
            .header("accept", "application/json")
            .send()
            .await?;
            
        if !response.status().is_success() {
            return Err(format!("Pyth price feeds API error: {}", response.status()).into());
        }
        
        let price_feeds: Vec<PriceFeedInfo> = response.json().await?;
        
        // Filter and search through price feeds
        let query_lower = query.to_lowercase();
        let mut matching_assets = Vec::new();
        
        for feed in price_feeds {
            // Skip if asset type doesn't match filter
            if let Some(filter_type) = asset_type_filter {
                if feed.attributes.asset_type != filter_type {
                    continue;
                }
            }
            
            // Check if query matches base symbol, description, or display symbol
            let matches = feed.attributes.base.to_lowercase().contains(&query_lower)
                || feed.attributes.description.as_ref()
                    .map_or(false, |desc| desc.to_lowercase().contains(&query_lower))
                || feed.attributes.display_symbol.as_ref()
                    .map_or(false, |symbol| symbol.to_lowercase().contains(&query_lower));
            
            if matches {
                let base = feed.attributes.base.clone();
                matching_assets.push(crate::handlers::assets::AssetInfo {
                    price_feed_id: feed.id,
                    symbol: feed.attributes.symbol,
                    base: feed.attributes.base,
                    quote_currency: feed.attributes.quote_currency,
                    asset_type: feed.attributes.asset_type,
                    description: feed.attributes.description.unwrap_or_else(|| "".to_string()),
                    display_symbol: feed.attributes.display_symbol.unwrap_or_else(|| base),
                });
                
                // Stop if we've reached the limit
                if matching_assets.len() >= limit {
                    break;
                }
            }
        }
        
        tracing::info!("Found {} matching assets for query: {}", matching_assets.len(), query);
        Ok(matching_assets)
    }
}