-- Fix schema to ensure portfolio_assets table exists
-- This migration creates the portfolio_assets table if it doesn't exist from the first migration

-- Create portfolio_assets table if it doesn't exist
CREATE TABLE IF NOT EXISTS portfolio_assets (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    name VARCHAR(255) NOT NULL,
    ticker VARCHAR(20) NOT NULL,
    quantity DECIMAL(20, 8) NOT NULL CHECK (quantity > 0),
    average_price DECIMAL(20, 8) NOT NULL CHECK (average_price > 0),
    pyth_feed_id VARCHAR(64),
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- Create index if it doesn't exist
DO $$
BEGIN
    IF NOT EXISTS (SELECT 1 FROM pg_indexes WHERE indexname = 'idx_portfolio_assets_user_id') THEN
        CREATE INDEX idx_portfolio_assets_user_id ON portfolio_assets(user_id);
    END IF;
    
    IF NOT EXISTS (SELECT 1 FROM pg_indexes WHERE indexname = 'idx_portfolio_assets_ticker') THEN
        CREATE INDEX idx_portfolio_assets_ticker ON portfolio_assets(ticker);
    END IF;
END
$$;

-- Create trigger if it doesn't exist
DO $$
BEGIN
    IF NOT EXISTS (SELECT 1 FROM pg_trigger WHERE tgname = 'update_portfolio_assets_updated_at') THEN
        CREATE TRIGGER update_portfolio_assets_updated_at BEFORE UPDATE ON portfolio_assets
            FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();
    END IF;
END
$$;