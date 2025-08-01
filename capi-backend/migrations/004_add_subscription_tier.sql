-- Add subscription_tier column to users table for authentication system

-- Add subscription_tier column to users
ALTER TABLE users 
ADD COLUMN subscription_tier VARCHAR(20) NOT NULL DEFAULT 'free' 
CHECK (subscription_tier IN ('free', 'pro'));

-- Create index for subscription tier queries
CREATE INDEX idx_users_subscription_tier ON users(subscription_tier);