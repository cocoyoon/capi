//! Utility modules with zero-cost abstractions

pub mod errors;
pub mod types;
pub mod validation;
pub mod jwt;

// Re-export commonly used utilities
pub use errors::{AppError, Result};
pub use types::*;
pub use validation::*;
pub use jwt::{JwtService, AuthenticatedUser};