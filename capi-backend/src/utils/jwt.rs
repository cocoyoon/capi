//! JWT utilities with zero-cost abstractions

use jsonwebtoken::{decode, encode, Algorithm, DecodingKey, EncodingKey, Header, Validation};
use std::time::{SystemTime, UNIX_EPOCH};
use crate::{
    models::user::{User, Claims},
    utils::errors::{AppError, Result},
};

/// JWT configuration with compile-time optimization
pub struct JwtService;

impl JwtService {
    /// Token expiration time in seconds (24 hours)
    const TOKEN_EXPIRATION: u64 = 24 * 60 * 60;
    
    /// Get JWT secret from environment
    #[inline(always)]
    fn get_secret() -> Result<String> {
        std::env::var("JWT_SECRET")
            .or_else(|_| std::env::var("JWT_SECRET_KEY"))
            .map_err(|_| AppError::Internal)
    }
    
    /// Get current timestamp
    #[inline(always)]
    fn now() -> usize {
        SystemTime::now()
            .duration_since(UNIX_EPOCH)
            .unwrap()
            .as_secs() as usize
    }
    
    /// Generate JWT token for user
    pub fn generate_token(user: &User) -> Result<String> {
        let secret = Self::get_secret()?;
        let now = Self::now();
        let exp = now + Self::TOKEN_EXPIRATION as usize;
        
        let claims = user.to_claims(exp, now);
        
        let header = Header::new(Algorithm::HS256);
        let encoding_key = EncodingKey::from_secret(secret.as_ref());
        
        encode(&header, &claims, &encoding_key)
            .map_err(AppError::Jwt)
    }
    
    /// Validate JWT token and extract claims
    pub fn validate_token(token: &str) -> Result<Claims> {
        let secret = Self::get_secret()?;
        let decoding_key = DecodingKey::from_secret(secret.as_ref());
        
        let mut validation = Validation::new(Algorithm::HS256);
        validation.validate_exp = true;
        validation.validate_nbf = false;
        
        let token_data = decode::<Claims>(token, &decoding_key, &validation)
            .map_err(AppError::Jwt)?;
            
        Ok(token_data.claims)
    }
    
    /// Extract token from Authorization header
    pub fn extract_token_from_header(auth_header: &str) -> Result<&str> {
        if auth_header.starts_with("Bearer ") {
            Ok(&auth_header[7..])
        } else {
            Err(AppError::Unauthorized)
        }
    }
    
    /// Get token expiration in seconds
    #[inline(always)]
    pub const fn token_expiration() -> u64 {
        Self::TOKEN_EXPIRATION
    }
}

/// JWT middleware extractor for protected routes
#[derive(Debug, Clone)]
pub struct AuthenticatedUser {
    pub user_id: uuid::Uuid,
    pub email: String,
}

impl AuthenticatedUser {
    /// Create from validated claims
    pub fn from_claims(claims: Claims) -> Result<Self> {
        let user_id = claims.user_id().map_err(|_| AppError::Unauthorized)?;
        Ok(Self {
            user_id,
            email: claims.email,
        })
    }
}

/// JWT middleware for Axum
use axum::{
    extract::FromRequestParts,
    http::{header::AUTHORIZATION, request::Parts},
};

#[axum::async_trait]
impl<S> FromRequestParts<S> for AuthenticatedUser
where
    S: Send + Sync,
{
    type Rejection = AppError;
    
    async fn from_request_parts(parts: &mut Parts, _state: &S) -> Result<Self> {
        // Extract Authorization header
        let auth_header = parts
            .headers
            .get(AUTHORIZATION)
            .and_then(|header| header.to_str().ok())
            .ok_or(AppError::Unauthorized)?;
            
        // Extract token from header
        let token = JwtService::extract_token_from_header(auth_header)?;
        
        // Validate token and extract claims
        let claims = JwtService::validate_token(token)?;
        
        // Convert to authenticated user
        Self::from_claims(claims)
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use uuid::Uuid;
    use chrono::Utc;
    
    fn create_test_user() -> User {
        User {
            id: Uuid::new_v4(),
            email: "test@example.com".to_string(),
            password_hash: "hashed_password".to_string(),
            subscription_tier: "free".to_string(),
            created_at: Utc::now(),
            updated_at: Utc::now(),
        }
    }
    
    #[test]
    fn test_token_generation_and_validation() {
        // Set test JWT secret
        std::env::set_var("JWT_SECRET", "test_secret_key_that_is_long_enough");
        
        let user = create_test_user();
        
        // Generate token
        let token = JwtService::generate_token(&user).unwrap();
        assert!(!token.is_empty());
        
        // Validate token
        let claims = JwtService::validate_token(&token).unwrap();
        assert_eq!(claims.email, user.email);
        assert_eq!(claims.user_id().unwrap(), user.id);
    }
    
    #[test]
    fn test_header_extraction() {
        let header = "Bearer eyJ0eXAiOiJKV1QiLCJhbGciOiJIUzI1NiJ9";
        let token = JwtService::extract_token_from_header(header).unwrap();
        assert_eq!(token, "eyJ0eXAiOiJKV1QiLCJhbGciOiJIUzI1NiJ9");
        
        // Test invalid header
        let invalid_header = "Invalid header";
        assert!(JwtService::extract_token_from_header(invalid_header).is_err());
    }
}