-- Add daily portfolio snapshots table for real-time intraday chart data
-- This table stores temporary 5-minute interval snapshots for the current day only
-- Data is cleared daily at midnight after being aggregated into portfolio_history

CREATE TABLE daily_portfolio_snapshots (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    snapshot_time TIME NOT NULL,
    snapshot_date DATE NOT NULL DEFAULT CURRENT_DATE,
    portfolio_value DECIMAL(20,8) NOT NULL CHECK (portfolio_value >= 0),
    total_invested DECIMAL(20,8) NOT NULL CHECK (total_invested >= 0),
    profit_loss DECIMAL(20,8) NOT NULL,
    profit_loss_percent DECIMAL(10,4) NOT NULL,
    daily_change DECIMAL(20,8) NOT NULL DEFAULT 0,
    daily_change_percent DECIMAL(10,4) NOT NULL DEFAULT 0,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Indexes for fast querying
CREATE INDEX idx_daily_snapshots_user_date ON daily_portfolio_snapshots(user_id, snapshot_date);
CREATE INDEX idx_daily_snapshots_time ON daily_portfolio_snapshots(snapshot_date, snapshot_time);
CREATE INDEX idx_daily_snapshots_user_time ON daily_portfolio_snapshots(user_id, snapshot_date, snapshot_time);

-- Unique constraint to prevent duplicate snapshots for same user at same time
CREATE UNIQUE INDEX idx_daily_snapshots_unique ON daily_portfolio_snapshots(user_id, snapshot_date, snapshot_time);

-- Comments for documentation
COMMENT ON TABLE daily_portfolio_snapshots IS 'Temporary storage for intraday portfolio snapshots (5-minute intervals). Data is automatically cleaned up daily.';
COMMENT ON COLUMN daily_portfolio_snapshots.snapshot_time IS 'Time within the day (HH:MM:SS)';
COMMENT ON COLUMN daily_portfolio_snapshots.snapshot_date IS 'Date of the snapshot (usually TODAY)';
COMMENT ON COLUMN daily_portfolio_snapshots.portfolio_value IS 'Total portfolio value at snapshot time';
COMMENT ON COLUMN daily_portfolio_snapshots.profit_loss_percent IS 'Overall profit/loss percentage since initial investment';
COMMENT ON COLUMN daily_portfolio_snapshots.daily_change IS 'Change in portfolio value since start of day (00:00)';
COMMENT ON COLUMN daily_portfolio_snapshots.daily_change_percent IS 'Percentage change since start of day';