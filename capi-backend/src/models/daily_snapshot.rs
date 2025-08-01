use serde::{Deserialize, Serialize};
use sqlx::FromRow;
use uuid::Uuid;
use chrono::{NaiveDate, NaiveTime, DateTime, Utc};
use rust_decimal::Decimal;

/// Daily portfolio snapshot for intraday chart data
/// Stores 5-minute interval snapshots for real-time chart visualization
#[derive(Debug, Clone, Serialize, Deserialize, FromRow)]
pub struct DailyPortfolioSnapshot {
    pub id: Uuid,
    pub user_id: Uuid,
    pub snapshot_time: NaiveTime,
    pub snapshot_date: NaiveDate,
    pub portfolio_value: Decimal,
    pub total_invested: Decimal,
    pub profit_loss: Decimal,
    pub profit_loss_percent: Decimal,
    pub daily_change: Decimal,
    pub daily_change_percent: Decimal,
    pub created_at: DateTime<Utc>,
}

/// Request to create a new daily snapshot
#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct CreateDailySnapshotRequest {
    pub user_id: Uuid,
    pub portfolio_value: Decimal,
    pub total_invested: Decimal,
    pub profit_loss: Decimal,
    pub profit_loss_percent: Decimal,
    pub daily_change: Decimal,
    pub daily_change_percent: Decimal,
}

/// Response for daily chart data
#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct DailyChartResponse {
    pub user_id: Uuid,
    pub date: NaiveDate,
    pub snapshots: Vec<DailyChartPoint>,
    pub current_time: NaiveTime,
    pub is_real_time: bool,
}

/// Individual chart data point for daily visualization
#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct DailyChartPoint {
    pub time: String, // HH:MM format for frontend
    pub portfolio_value: String, // Decimal as string for precision
    pub profit_loss_percent: String,
    pub daily_change: String,
    pub daily_change_percent: String,
    pub is_current_time: bool,
}

impl From<DailyPortfolioSnapshot> for DailyChartPoint {
    fn from(snapshot: DailyPortfolioSnapshot) -> Self {
        Self {
            time: snapshot.snapshot_time.format("%H:%M").to_string(),
            portfolio_value: snapshot.portfolio_value.to_string(),
            profit_loss_percent: snapshot.profit_loss_percent.to_string(),
            daily_change: snapshot.daily_change.to_string(),
            daily_change_percent: snapshot.daily_change_percent.to_string(),
            is_current_time: false, // Set by service logic
        }
    }
}

impl DailyPortfolioSnapshot {
    /// Create a new snapshot with current time
    pub fn new(request: CreateDailySnapshotRequest) -> Self {
        let now = Utc::now();
        Self {
            id: Uuid::new_v4(),
            user_id: request.user_id,
            snapshot_time: now.time().into(),
            snapshot_date: now.date_naive(),
            portfolio_value: request.portfolio_value,
            total_invested: request.total_invested,
            profit_loss: request.profit_loss,
            profit_loss_percent: request.profit_loss_percent,
            daily_change: request.daily_change,
            daily_change_percent: request.daily_change_percent,
            created_at: now,
        }
    }

    /// Check if this snapshot is from today
    pub fn is_today(&self) -> bool {
        let today = Utc::now().date_naive();
        self.snapshot_date == today
    }

    /// Get formatted time string (HH:MM)
    pub fn formatted_time(&self) -> String {
        self.snapshot_time.format("%H:%M").to_string()
    }
}

/// Filters for querying daily snapshots
#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct DailySnapshotFilters {
    pub user_id: Option<Uuid>,
    pub date: Option<NaiveDate>,
    pub start_time: Option<NaiveTime>,
    pub end_time: Option<NaiveTime>,
    pub limit: Option<i64>,
}

impl Default for DailySnapshotFilters {
    fn default() -> Self {
        Self {
            user_id: None,
            date: Some(Utc::now().date_naive()), // Default to today
            start_time: None,
            end_time: None,
            limit: Some(288), // 24 hours * 12 (5-minute intervals)
        }
    }
}