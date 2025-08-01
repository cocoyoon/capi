//! User models with zero-cost abstractions

use serde::{Deserialize, Serialize};
use sqlx::FromRow;
use chrono::{DateTime, Utc};
use uuid::Uuid;

/// User domain model
#[derive(Debug, Clone, Serialize, Deserialize, FromRow)]
pub struct User {
    pub id: Uuid,
    pub email: String,
    #[serde(skip_serializing)] // Security: never serialize password hash
    pub password_hash: String,
    pub subscription_tier: String,
    pub created_at: DateTime<Utc>,
    pub updated_at: DateTime<Utc>,
}

/// User response DTO
#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct UserResponse {
    pub id: Uuid,
    pub email: String,
    pub subscription_tier: String,
    pub created_at: DateTime<Utc>,
}

/// Create user request
#[derive(Debug, Clone, Deserialize)]
pub struct CreateUserRequest {
    pub email: String,
    pub password: String,
}

/// Login request with minimal allocation
#[derive(Debug, Clone, Deserialize)]
pub struct LoginRequest {
    pub email: String,
    pub password: String,
}

/// JWT claims
#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct Claims {
    pub sub: String,        // User ID (UUID as string)
    pub email: String,      // User email
    pub exp: usize,         // Expiration timestamp
    pub iat: usize,         // Issued at timestamp
}

/// Authentication response
#[derive(Debug, Clone, Serialize)]
pub struct AuthResponse {
    pub access_token: String,
    pub token_type: String,
    pub expires_in: u64,
    pub user: UserResponse,
}

impl User {
    /// Convert to response DTO
    pub fn to_response(self) -> UserResponse {
        UserResponse {
            id: self.id,
            email: self.email,
            subscription_tier: self.subscription_tier,
            created_at: self.created_at,
        }
    }

    /// Create JWT claims from user
    pub fn to_claims(&self, exp: usize, iat: usize) -> Claims {
        Claims {
            sub: self.id.to_string(),
            email: self.email.clone(),
            exp,
            iat,
        }
    }
}

impl Claims {
    /// Extract user ID from claims
    pub fn user_id(&self) -> Result<Uuid, Box<dyn std::error::Error>> {
        Uuid::parse_str(&self.sub)
            .map_err(|e| e.into())
    }
}