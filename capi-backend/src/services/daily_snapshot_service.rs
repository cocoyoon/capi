use uuid::Uuid;
use chrono::{NaiveDate, NaiveTime, Utc, Timelike};
use rust_decimal::Decimal;
use std::collections::HashMap;
use crate::models::{
    daily_snapshot::{DailyPortfolioSnapshot, CreateDailySnapshotRequest, DailyChartResponse, DailyChartPoint},
    portfolio::UserAsset,
};
use crate::repositories::{DailySnapshotRepository, AssetRepository};
use crate::database::DatabasePool;
use crate::utils::errors::AppError;

pub struct DailySnapshotService;

impl DailySnapshotService {
    /// Create a snapshot for a specific user's current portfolio
    pub async fn create_user_snapshot(user_id: Uuid) -> Result<DailyPortfolioSnapshot, AppError> {
        let pool = DatabasePool::get();
        
        // Get user's current portfolio assets
        let user_assets = AssetRepository::find_by_user_id(user_id).await?;
        
        if user_assets.is_empty() {
            tracing::debug!("User {} has no assets, skipping snapshot", user_id);
            return Err(AppError::NotFound);
        }

        // Calculate basic portfolio metrics (simplified for now)
        let mut total_value = Decimal::ZERO;
        let mut total_invested = Decimal::ZERO;
        
        for asset in &user_assets {
            let asset_value = asset.quantity * asset.average_price;
            total_value += asset_value;
            total_invested += asset_value; // Using average price for now
        }

        let profit_loss = total_value - total_invested;
        let profit_loss_percent = if total_invested > Decimal::ZERO {
            (profit_loss / total_invested) * Decimal::from(100)
        } else {
            Decimal::ZERO
        };

        // For now, set daily change to 0 (we'll implement this later)
        let daily_change = Decimal::ZERO;
        let daily_change_percent = Decimal::ZERO;

        // Create snapshot request
        let request = CreateDailySnapshotRequest {
            user_id,
            portfolio_value: total_value,
            total_invested,
            profit_loss,
            profit_loss_percent,
            daily_change,
            daily_change_percent,
        };

        // Save to database
        let snapshot = DailySnapshotRepository::create(pool.inner(), request).await?;
        
        tracing::info!(
            "Created snapshot for user {}: ${} ({}% daily change)",
            user_id,
            total_value,
            daily_change_percent
        );

        Ok(snapshot)
    }

    /// Create snapshots for all active users (called by scheduler)
    pub async fn create_all_user_snapshots() -> Result<usize, AppError> {
        let pool = DatabasePool::get();
        
        // Get all users who have portfolio assets
        let active_users = AssetRepository::get_users_with_assets(pool.inner()).await?;
        let mut success_count = 0;
        let mut error_count = 0;

        tracing::info!("Creating snapshots for {} active users", active_users.len());

        for user_id in active_users {
            match Self::create_user_snapshot(user_id).await {
                Ok(_) => success_count += 1,
                Err(e) => {
                    error_count += 1;
                    tracing::warn!("Failed to create snapshot for user {}: {}", user_id, e);
                }
            }
        }

        tracing::info!(
            "Snapshot batch complete: {} success, {} errors",
            success_count,
            error_count
        );

        Ok(success_count)
    }

    /// Get today's chart data for a user
    pub async fn get_today_chart_data(user_id: Uuid) -> Result<DailyChartResponse, AppError> {
        let pool = DatabasePool::get();
        let today = Utc::now().date_naive();
        let current_time = Utc::now().time();

        let snapshots = DailySnapshotRepository::get_today_snapshots(pool.inner(), user_id).await?;

        let mut chart_points: Vec<DailyChartPoint> = snapshots
            .into_iter()
            .map(|snapshot| {
                let mut point = DailyChartPoint::from(snapshot.clone());
                // Mark current time point
                point.is_current_time = Self::is_current_time_point(&snapshot.snapshot_time, &current_time);
                point
            })
            .collect();

        // If we have no snapshots, create an initial one
        if chart_points.is_empty() {
            tracing::info!("No snapshots found for user {} today, creating initial snapshot", user_id);
            match Self::create_user_snapshot(user_id).await {
                Ok(snapshot) => {
                    let mut point = DailyChartPoint::from(snapshot);
                    point.is_current_time = true;
                    chart_points.push(point);
                }
                Err(e) => {
                    tracing::warn!("Failed to create initial snapshot for user {}: {}", user_id, e);
                    return Err(e);
                }
            }
        }

        Ok(DailyChartResponse {
            user_id,
            date: today,
            snapshots: chart_points,
            current_time,
            is_real_time: true,
        })
    }

    /// Check if a snapshot time is close to current time (within 5 minutes)
    fn is_current_time_point(snapshot_time: &NaiveTime, current_time: &NaiveTime) -> bool {
        let snapshot_seconds = snapshot_time.num_seconds_from_midnight();
        let current_seconds = current_time.num_seconds_from_midnight();
        
        // Consider points within 5 minutes (300 seconds) as "current"
        let diff = (snapshot_seconds as i32 - current_seconds as i32).abs();
        diff <= 300
    }

    /// Clean up old snapshots (called daily at midnight)
    pub async fn cleanup_old_snapshots() -> Result<u64, AppError> {
        let pool = DatabasePool::get();
        let cutoff_date = Utc::now().date_naive() - chrono::Duration::days(1);
        
        let deleted_count = DailySnapshotRepository::delete_snapshots_before_date(pool.inner(), cutoff_date).await?;
        
        tracing::info!("Cleaned up {} old daily snapshots", deleted_count);
        Ok(deleted_count)
    }

    /// Get snapshot statistics for monitoring
    pub async fn get_snapshot_stats() -> Result<HashMap<String, i64>, AppError> {
        let pool = DatabasePool::get();
        let today = Utc::now().date_naive();
        
        // Get total snapshots created today
        let today_count: i64 = sqlx::query_scalar(
            "SELECT COUNT(*) FROM daily_portfolio_snapshots WHERE snapshot_date = $1"
        )
        .bind(today)
        .fetch_one(pool.inner())
        .await
        .map_err(AppError::Database)?;

        // Get unique users with snapshots today
        let active_users: i64 = sqlx::query_scalar(
            "SELECT COUNT(DISTINCT user_id) FROM daily_portfolio_snapshots WHERE snapshot_date = $1"
        )
        .bind(today)
        .fetch_one(pool.inner())
        .await
        .map_err(AppError::Database)?;

        let mut stats = HashMap::new();
        stats.insert("snapshots_today".to_string(), today_count);
        stats.insert("active_users_today".to_string(), active_users);
        
        Ok(stats)
    }
}