use tokio::time::{interval, Duration};
use chrono::Utc;
use crate::services::DailySnapshotService;

/// Background scheduler for periodic portfolio snapshots
pub struct SnapshotScheduler;

impl SnapshotScheduler {
    /// Start the 5-minute portfolio snapshot scheduler
    pub async fn start_portfolio_snapshots() {
        tracing::info!("Starting portfolio snapshot scheduler (5-minute intervals)");
        
        let mut interval_timer = interval(Duration::from_secs(300)); // 5 minutes
        
        loop {
            interval_timer.tick().await;
            
            let start_time = Utc::now();
            tracing::debug!("Starting portfolio snapshot batch at {}", start_time);
            
            match DailySnapshotService::create_all_user_snapshots().await {
                Ok(count) => {
                    let duration = Utc::now() - start_time;
                    tracing::info!(
                        "Completed portfolio snapshots: {} users in {}ms",
                        count,
                        duration.num_milliseconds()
                    );
                }
                Err(e) => {
                    tracing::error!("Portfolio snapshot batch failed: {}", e);
                }
            }
        }
    }

    /// Start the daily cleanup scheduler (runs at midnight)
    pub async fn start_daily_cleanup() {
        tracing::info!("Starting daily cleanup scheduler");
        
        // Calculate seconds until next midnight
        let now = Utc::now();
        let next_midnight = (now.date_naive() + chrono::Duration::days(1))
            .and_hms_opt(0, 0, 0)
            .unwrap()
            .and_utc();
        let seconds_until_midnight = (next_midnight - now).num_seconds() as u64;
        
        // Wait until midnight, then run every 24 hours
        tokio::time::sleep(Duration::from_secs(seconds_until_midnight)).await;
        
        let mut daily_timer = interval(Duration::from_secs(86400)); // 24 hours
        
        loop {
            daily_timer.tick().await;
            
            tracing::info!("Starting daily cleanup at midnight");
            
            match DailySnapshotService::cleanup_old_snapshots().await {
                Ok(deleted_count) => {
                    tracing::info!("Daily cleanup completed: {} snapshots deleted", deleted_count);
                }
                Err(e) => {
                    tracing::error!("Daily cleanup failed: {}", e);
                }
            }
        }
    }

    /// Start all schedulers concurrently
    pub async fn start_all() {
        tracing::info!("Starting all background schedulers");
        
        tokio::join!(
            Self::start_portfolio_snapshots(),
            Self::start_daily_cleanup(),
        );
    }

    /// Health check for scheduler status
    pub async fn get_scheduler_health() -> serde_json::Value {
        let stats = match DailySnapshotService::get_snapshot_stats().await {
            Ok(stats) => stats,
            Err(e) => {
                tracing::warn!("Failed to get snapshot stats: {}", e);
                std::collections::HashMap::new()
            }
        };

        serde_json::json!({
            "scheduler_status": "running",
            "snapshot_stats": stats,
            "last_check": Utc::now().to_rfc3339()
        })
    }
}