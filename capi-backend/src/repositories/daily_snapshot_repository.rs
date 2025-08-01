use uuid::Uuid;
use chrono::{NaiveDate, Utc};
use sqlx::PgPool;
use crate::models::daily_snapshot::{DailyPortfolioSnapshot, CreateDailySnapshotRequest};
use crate::utils::errors::AppError;

pub struct DailySnapshotRepository;

impl DailySnapshotRepository {
    /// Create a new daily portfolio snapshot
    pub async fn create(
        pool: &PgPool,
        request: CreateDailySnapshotRequest,
    ) -> Result<DailyPortfolioSnapshot, AppError> {
        let now = Utc::now();
        let snapshot_time = now.time();
        let snapshot_date = now.date_naive();

        let snapshot = sqlx::query_as::<_, DailyPortfolioSnapshot>(
            r#"
            INSERT INTO daily_portfolio_snapshots (
                user_id, snapshot_time, snapshot_date, portfolio_value, 
                total_invested, profit_loss, profit_loss_percent,
                daily_change, daily_change_percent
            ) VALUES ($1, $2, $3, $4, $5, $6, $7, $8, $9)
            RETURNING *
            "#,
        )
        .bind(request.user_id)
        .bind(snapshot_time)
        .bind(snapshot_date)
        .bind(request.portfolio_value)
        .bind(request.total_invested)
        .bind(request.profit_loss)
        .bind(request.profit_loss_percent)
        .bind(request.daily_change)
        .bind(request.daily_change_percent)
        .fetch_one(pool)
        .await
        .map_err(|e| {
            tracing::error!("Failed to create daily snapshot: {}", e);
            AppError::Database(e)
        })?;

        tracing::info!(
            "Created daily snapshot for user {} at {} with value ${}",
            request.user_id,
            snapshot_time.format("%H:%M:%S"),
            request.portfolio_value
        );

        Ok(snapshot)
    }

    /// Get today's snapshots for a specific user
    pub async fn get_today_snapshots(
        pool: &PgPool,
        user_id: Uuid,
    ) -> Result<Vec<DailyPortfolioSnapshot>, AppError> {
        let today = Utc::now().date_naive();

        let snapshots = sqlx::query_as::<_, DailyPortfolioSnapshot>(
            r#"
            SELECT * FROM daily_portfolio_snapshots
            WHERE user_id = $1 AND snapshot_date = $2
            ORDER BY snapshot_time ASC
            "#,
        )
        .bind(user_id)
        .bind(today)
        .fetch_all(pool)
        .await
        .map_err(|e| {
            tracing::error!("Failed to fetch today's snapshots for user {}: {}", user_id, e);
            AppError::Database(e)
        })?;

        tracing::debug!(
            "Retrieved {} snapshots for user {} on {}",
            snapshots.len(),
            user_id,
            today
        );

        Ok(snapshots)
    }

    /// Get snapshots for a specific date and user
    pub async fn get_snapshots_by_date(
        pool: &PgPool,
        user_id: Uuid,
        date: NaiveDate,
    ) -> Result<Vec<DailyPortfolioSnapshot>, AppError> {
        let snapshots = sqlx::query_as::<_, DailyPortfolioSnapshot>(
            r#"
            SELECT * FROM daily_portfolio_snapshots
            WHERE user_id = $1 AND snapshot_date = $2
            ORDER BY snapshot_time ASC
            "#,
        )
        .bind(user_id)
        .bind(date)
        .fetch_all(pool)
        .await
        .map_err(|e| {
            tracing::error!("Failed to fetch snapshots for user {} on {}: {}", user_id, date, e);
            AppError::Database(e)
        })?;

        Ok(snapshots)
    }

    /// Delete snapshots older than specified date
    pub async fn delete_snapshots_before_date(
        pool: &PgPool,
        cutoff_date: NaiveDate,
    ) -> Result<u64, AppError> {
        let result = sqlx::query(
            "DELETE FROM daily_portfolio_snapshots WHERE snapshot_date < $1"
        )
        .bind(cutoff_date)
        .execute(pool)
        .await
        .map_err(|e| {
            tracing::error!("Failed to delete old snapshots before {}: {}", cutoff_date, e);
            AppError::Database(e)
        })?;

        let deleted_count = result.rows_affected();
        tracing::info!(
            "Deleted {} old daily snapshots before {}",
            deleted_count,
            cutoff_date
        );

        Ok(deleted_count)
    }

    /// Get the latest snapshot for a user on a specific date
    pub async fn get_latest_snapshot_for_date(
        pool: &PgPool,
        user_id: Uuid,
        date: NaiveDate,
    ) -> Result<Option<DailyPortfolioSnapshot>, AppError> {
        let snapshot = sqlx::query_as::<_, DailyPortfolioSnapshot>(
            r#"
            SELECT * FROM daily_portfolio_snapshots
            WHERE user_id = $1 AND snapshot_date = $2
            ORDER BY snapshot_time DESC
            LIMIT 1
            "#,
        )
        .bind(user_id)
        .bind(date)
        .fetch_optional(pool)
        .await
        .map_err(|e| {
            tracing::error!("Failed to fetch latest snapshot for user {} on {}: {}", user_id, date, e);
            AppError::Database(e)
        })?;

        Ok(snapshot)
    }

    /// Get the first snapshot of the day for calculating daily change
    pub async fn get_first_snapshot_of_day(
        pool: &PgPool,
        user_id: Uuid,
        date: NaiveDate,
    ) -> Result<Option<DailyPortfolioSnapshot>, AppError> {
        let snapshot = sqlx::query_as::<_, DailyPortfolioSnapshot>(
            r#"
            SELECT * FROM daily_portfolio_snapshots
            WHERE user_id = $1 AND snapshot_date = $2
            ORDER BY snapshot_time ASC
            LIMIT 1
            "#,
        )
        .bind(user_id)
        .bind(date)
        .fetch_optional(pool)
        .await
        .map_err(|e| {
            tracing::error!("Failed to fetch first snapshot for user {} on {}: {}", user_id, date, e);
            AppError::Database(e)
        })?;

        Ok(snapshot)
    }

    /// Check if user has any snapshots today
    pub async fn has_snapshots_today(
        pool: &PgPool,
        user_id: Uuid,
    ) -> Result<bool, AppError> {
        let today = Utc::now().date_naive();

        let count: i64 = sqlx::query_scalar(
            "SELECT COUNT(*) FROM daily_portfolio_snapshots WHERE user_id = $1 AND snapshot_date = $2"
        )
        .bind(user_id)
        .bind(today)
        .fetch_one(pool)
        .await
        .map_err(|e| {
            tracing::error!("Failed to check snapshots for user {}: {}", user_id, e);
            AppError::Database(e)
        })?;

        Ok(count > 0)
    }

    /// Get snapshot count for a specific date
    pub async fn get_snapshot_count_for_date(
        pool: &PgPool,
        user_id: Uuid,
        date: NaiveDate,
    ) -> Result<i64, AppError> {
        let count: i64 = sqlx::query_scalar(
            "SELECT COUNT(*) FROM daily_portfolio_snapshots WHERE user_id = $1 AND snapshot_date = $2"
        )
        .bind(user_id)
        .bind(date)
        .fetch_one(pool)
        .await
        .map_err(|e| {
            tracing::error!("Failed to get snapshot count for user {} on {}: {}", user_id, date, e);
            AppError::Database(e)
        })?;

        Ok(count)
    }
}