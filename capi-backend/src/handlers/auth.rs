//! Authentication handlers with zero-cost abstractions

use axum::{
    extract::Json,
    http::StatusCode,
    response::{IntoResponse, Json as ResponseJson},
};
use serde_json::json;

use crate::{
    models::user::{CreateUserRequest, LoginRequest, AuthResponse},
    repositories::user_repository::UserRepository,
    utils::{
        errors::{AppError, Result},
        jwt::{JwtService, AuthenticatedUser},
        validation::ValidationExt,
    },
};

/// Register new user endpoint
/// POST /auth/register
pub async fn register(
    Json(request): Json<CreateUserRequest>,
) -> Result<impl IntoResponse> {
    tracing::info!("User registration attempt for email: {}", request.email);
    
    // Validate request
    validate_registration_request(&request)?;
    
    // Create user in database
    let user = UserRepository::create(request).await?;
    
    // Generate JWT token
    let token = JwtService::generate_token(&user)?;
    
    // Create response
    let response = AuthResponse {
        access_token: token,
        token_type: "Bearer".to_string(),
        expires_in: JwtService::token_expiration(),
        user: user.to_response(),
    };
    
    tracing::info!("User registered successfully with ID: {}", response.user.id);
    
    Ok((StatusCode::CREATED, ResponseJson(response)))
}

/// Login user endpoint
/// POST /auth/login
pub async fn login(
    Json(request): Json<LoginRequest>,
) -> Result<impl IntoResponse> {
    tracing::info!("Login attempt for email: {}", request.email);
    
    // Validate request
    validate_login_request(&request)?;
    
    // Find user by email
    let user = UserRepository::find_by_email(&request.email)
        .await?
        .ok_or(AppError::Unauthorized)?;
    
    // Verify password
    verify_password(&request.password, &user.password_hash)?;
    
    // Generate JWT token
    let token = JwtService::generate_token(&user)?;
    
    // Create response
    let response = AuthResponse {
        access_token: token,
        token_type: "Bearer".to_string(),
        expires_in: JwtService::token_expiration(),
        user: user.to_response(),
    };
    
    tracing::info!("User logged in successfully with ID: {}", response.user.id);
    
    Ok(ResponseJson(response))
}

/// Get current user endpoint (protected)
/// GET /auth/me
pub async fn get_current_user(
    authenticated_user: AuthenticatedUser,
) -> Result<impl IntoResponse> {
    tracing::debug!("Fetching current user profile for ID: {}", authenticated_user.user_id);
    
    // Find user by ID from JWT claims
    let user = UserRepository::find_by_id(authenticated_user.user_id)
        .await?
        .ok_or(AppError::NotFound)?;
    
    let response = user.to_response();
    
    Ok(ResponseJson(response))
}

/// Refresh token endpoint (protected)
/// POST /auth/refresh
pub async fn refresh_token(
    authenticated_user: AuthenticatedUser,
) -> Result<impl IntoResponse> {
    tracing::debug!("Refreshing token for user ID: {}", authenticated_user.user_id);
    
    // Find user by ID from JWT claims
    let user = UserRepository::find_by_id(authenticated_user.user_id)
        .await?
        .ok_or(AppError::NotFound)?;
    
    // Generate new JWT token
    let token = JwtService::generate_token(&user)?;
    
    // Create response
    let response = AuthResponse {
        access_token: token,
        token_type: "Bearer".to_string(),
        expires_in: JwtService::token_expiration(),
        user: user.to_response(),
    };
    
    tracing::info!("Token refreshed successfully for user ID: {}", response.user.id);
    
    Ok(ResponseJson(response))
}

/// Logout endpoint (protected)
/// POST /auth/logout
pub async fn logout(
    authenticated_user: AuthenticatedUser,
) -> Result<impl IntoResponse> {
    tracing::info!("User logout for ID: {}", authenticated_user.user_id);
    
    // In a more sophisticated implementation, you might:
    // 1. Add the token to a blacklist
    // 2. Store logout events in the database
    // 3. Invalidate refresh tokens
    
    // For now, we just return success (client should delete the token)
    Ok(ResponseJson(json!({
        "message": "Successfully logged out"
    })))
}

// MARK: - Validation Functions

fn validate_registration_request(request: &CreateUserRequest) -> Result<()> {
    if request.email.is_empty() {
        return Err(AppError::Validation {
            message: "Email is required".to_string(),
        });
    }
    
    if !request.email.is_valid_email() {
        return Err(AppError::Validation {
            message: "Invalid email format".to_string(),
        });
    }
    
    if request.password.is_empty() {
        return Err(AppError::Validation {
            message: "Password is required".to_string(),
        });
    }
    
    if request.password.len() < 6 {
        return Err(AppError::Validation {
            message: "Password must be at least 6 characters".to_string(),
        });
    }
    
    // Additional password complexity validation could go here
    
    Ok(())
}

fn validate_login_request(request: &LoginRequest) -> Result<()> {
    if request.email.is_empty() {
        return Err(AppError::Validation {
            message: "Email is required".to_string(),
        });
    }
    
    if !request.email.is_valid_email() {
        return Err(AppError::Validation {
            message: "Invalid email format".to_string(),
        });
    }
    
    if request.password.is_empty() {
        return Err(AppError::Validation {
            message: "Password is required".to_string(),
        });
    }
    
    Ok(())
}

fn verify_password(password: &str, hash: &str) -> Result<()> {
    let is_valid = bcrypt::verify(password, hash)
        .map_err(AppError::Bcrypt)?;
        
    if is_valid {
        Ok(())
    } else {
        Err(AppError::Unauthorized)
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    
    #[test]
    fn test_validate_registration_request() {
        // Valid request
        let valid_request = CreateUserRequest {
            email: "test@example.com".to_string(),
            password: "password123".to_string(),
        };
        assert!(validate_registration_request(&valid_request).is_ok());
        
        // Invalid email
        let invalid_email = CreateUserRequest {
            email: "invalid-email".to_string(),
            password: "password123".to_string(),
        };
        assert!(validate_registration_request(&invalid_email).is_err());
        
        // Short password
        let short_password = CreateUserRequest {
            email: "test@example.com".to_string(),
            password: "12345".to_string(),
        };
        assert!(validate_registration_request(&short_password).is_err());
    }
    
    #[test]
    fn test_validate_login_request() {
        // Valid request
        let valid_request = LoginRequest {
            email: "test@example.com".to_string(),
            password: "password123".to_string(),
        };
        assert!(validate_login_request(&valid_request).is_ok());
        
        // Empty email
        let empty_email = LoginRequest {
            email: "".to_string(),
            password: "password123".to_string(),
        };
        assert!(validate_login_request(&empty_email).is_err());
    }
}