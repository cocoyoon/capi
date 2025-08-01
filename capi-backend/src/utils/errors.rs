//! Zero-cost error handling using Rust's type system

use axum::{
    http::StatusCode,
    response::{IntoResponse, Response},
    Json,
};
use serde_json::json;
use thiserror::Error;

/// Application result type for zero-cost error propagation
pub type Result<T> = std::result::Result<T, AppError>;

/// Zero-cost error type using enum dispatch
#[derive(Error, Debug)]
pub enum AppError {
    #[error("Database error: {0}")]
    Database(#[from] sqlx::Error),

    #[error("JWT error: {0}")]
    Jwt(#[from] jsonwebtoken::errors::Error),

    #[error("Bcrypt error: {0}")]
    Bcrypt(#[from] bcrypt::BcryptError),

    #[error("HTTP client error: {0}")]
    Http(#[from] reqwest::Error),

    #[error("Serialization error: {0}")]
    Serialization(#[from] serde_json::Error),

    #[error("Validation error: {message}")]
    Validation { message: String },

    #[error("Authentication failed")]
    Unauthorized,

    #[error("Access forbidden")]
    Forbidden,

    #[error("Resource not found")]
    NotFound,

    #[error("Internal server error")]
    Internal,

    #[error("Bad request: {message}")]
    BadRequest { message: String },

    #[error("Rate limit exceeded")]
    RateLimit,

    #[error("Price feed error: {message}")]
    PriceFeed { message: String },
}

impl AppError {
    /// Zero-cost error code mapping
    #[inline(always)]
    pub const fn status_code(&self) -> StatusCode {
        match self {
            Self::Validation { .. } | Self::BadRequest { .. } => StatusCode::BAD_REQUEST,
            Self::Unauthorized => StatusCode::UNAUTHORIZED,
            Self::Forbidden => StatusCode::FORBIDDEN,
            Self::NotFound => StatusCode::NOT_FOUND,
            Self::RateLimit => StatusCode::TOO_MANY_REQUESTS,
            Self::Database(_) | Self::Internal => StatusCode::INTERNAL_SERVER_ERROR,
            _ => StatusCode::INTERNAL_SERVER_ERROR,
        }
    }

    /// Zero-cost error type classification
    #[inline(always)]
    pub const fn error_type(&self) -> &'static str {
        match self {
            Self::Database(_) => "database_error",
            Self::Jwt(_) => "jwt_error",
            Self::Bcrypt(_) => "bcrypt_error",
            Self::Http(_) => "http_error",
            Self::Serialization(_) => "serialization_error",
            Self::Validation { .. } => "validation_error",
            Self::Unauthorized => "unauthorized",
            Self::Forbidden => "forbidden",
            Self::NotFound => "not_found",
            Self::Internal => "internal_error",
            Self::BadRequest { .. } => "bad_request",
            Self::RateLimit => "rate_limit",
            Self::PriceFeed { .. } => "price_feed_error",
        }
    }
}

/// Zero-cost conversion to HTTP response
impl IntoResponse for AppError {
    fn into_response(self) -> Response {
        let status = self.status_code();
        let error_type = self.error_type();
        let message = self.to_string();

        tracing::error!(
            error_type = error_type,
            message = %message,
            "Request failed"
        );

        let body = Json(json!({
            "error": error_type,
            "message": message,
        }));

        (status, body).into_response()
    }
}

/// Compile-time validation error constructor
#[macro_export]
macro_rules! validation_error {
    ($msg:expr) => {
        $crate::utils::errors::AppError::Validation {
            message: $msg.to_string(),
        }
    };
}

/// Compile-time bad request error constructor
#[macro_export]
macro_rules! bad_request {
    ($msg:expr) => {
        $crate::utils::errors::AppError::BadRequest {
            message: $msg.to_string(),
        }
    };
}

/// Compile-time price feed error constructor
#[macro_export]
macro_rules! price_feed_error {
    ($msg:expr) => {
        $crate::utils::errors::AppError::PriceFeed {
            message: $msg.to_string(),
        }
    };
}