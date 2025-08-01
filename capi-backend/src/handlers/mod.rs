//! API handlers with zero-cost abstractions

pub mod assets;
pub mod prices;
pub mod portfolio;
pub mod auth;

// Re-export commonly used handlers
pub use assets::{search_assets, get_asset_types};
pub use prices::{get_prices, get_prices_by_feed_ids, get_supported_tickers};
pub use portfolio::{
    get_demo_portfolio, 
    get_user_portfolio, 
    get_current_user_portfolio,
    add_asset_to_portfolio, 
    add_asset_to_current_user_portfolio,
    update_portfolio_asset, 
    remove_asset_from_portfolio
};
pub use auth::{register, login, get_current_user, refresh_token, logout};