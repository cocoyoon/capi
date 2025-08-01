-- Add asset_id column to portfolio_assets table for proper FK relationship

-- Add asset_id column to portfolio_assets
ALTER TABLE portfolio_assets 
ADD COLUMN asset_id UUID;

-- Add foreign key constraint to assets table
ALTER TABLE portfolio_assets 
ADD CONSTRAINT fk_portfolio_assets_asset_id 
FOREIGN KEY (asset_id) REFERENCES assets(id) ON DELETE SET NULL;

-- Create index for performance
CREATE INDEX idx_portfolio_assets_asset_id ON portfolio_assets(asset_id);

-- Remove columns that are now redundant (name, ticker can be fetched from assets table)
-- For now, keep them for backward compatibility during transition
-- TODO: Remove redundant columns in future migration after data migration

-- Update trigger remains the same as it was already created