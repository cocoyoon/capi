//! Zero-cost domain models with compile-time optimization

pub mod user;
pub mod asset;
pub mod portfolio;
pub mod transaction;
pub mod daily_snapshot;

// Re-export commonly used models
pub use user::{User, CreateUserRequest, LoginRequest, UserResponse, AuthResponse, Claims};
pub use asset::{Asset, AssetResponse, CreateAssetRequest, AssetSearchFilters};
pub use portfolio::{UserAsset, UserAssetWithPrice, PortfolioSummary, CreateUserAssetRequest, UpdateUserAssetRequest};
pub use transaction::{Transaction, TransactionResponse, CreateTransactionRequest, TransactionType, TransactionFilters};
pub use daily_snapshot::{DailyPortfolioSnapshot, CreateDailySnapshotRequest, DailyChartResponse, DailyChartPoint, DailySnapshotFilters};