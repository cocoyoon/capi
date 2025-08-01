//! Compile-time validation utilities

use crate::{validation_error, utils::errors::{AppError, Result}};
use rust_decimal::Decimal;

/// Compile-time email validation regex
const EMAIL_REGEX: &str = r"^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$";

/// Zero-cost validation trait
pub trait Validate {
    type Error;
    
    /// Validate with compile-time optimization
    fn validate(&self) -> std::result::Result<(), Self::Error>;
}

/// Email validation with zero-cost abstraction
#[inline(always)]
pub fn validate_email(email: &str) -> Result<()> {
    if email.is_empty() {
        return Err(validation_error!("Email cannot be empty"));
    }
    
    if email.len() > 255 {
        return Err(validation_error!("Email too long"));
    }
    
    // Simple validation for performance (compile-time optimized)
    if !email.contains('@') || !email.contains('.') {
        return Err(validation_error!("Invalid email format"));
    }
    
    Ok(())
}

/// Password validation with zero-cost checks
#[inline(always)]
pub fn validate_password(password: &str) -> Result<()> {
    if password.len() < 8 {
        return Err(validation_error!("Password must be at least 8 characters"));
    }
    
    if password.len() > 128 {
        return Err(validation_error!("Password too long"));
    }
    
    Ok(())
}

/// Ticker validation with compile-time optimization
#[inline(always)]
pub const fn validate_ticker(ticker: &str) -> bool {
    !ticker.is_empty() && ticker.len() <= 10
}

/// Asset name validation
#[inline(always)]
pub fn validate_asset_name(name: &str) -> Result<()> {
    if name.is_empty() {
        return Err(validation_error!("Asset name cannot be empty"));
    }
    
    if name.len() > 255 {
        return Err(validation_error!("Asset name too long"));
    }
    
    Ok(())
}

/// Quantity validation with decimal precision
#[inline(always)]
pub fn validate_quantity(quantity: Decimal) -> Result<()> {
    if quantity <= Decimal::ZERO {
        return Err(validation_error!("Quantity must be positive"));
    }
    
    if quantity.scale() > 8 {
        return Err(validation_error!("Quantity has too many decimal places"));
    }
    
    Ok(())
}

/// Price validation with decimal precision
#[inline(always)]  
pub fn validate_price(price: Decimal) -> Result<()> {
    if price <= Decimal::ZERO {
        return Err(validation_error!("Price must be positive"));
    }
    
    if price.scale() > 8 {
        return Err(validation_error!("Price has too many decimal places"));
    }
    
    Ok(())
}

/// Compile-time range validation
#[inline(always)]
pub fn validate_range<T: PartialOrd>(value: T, min: T, max: T) -> bool {
    value >= min && value <= max
}

/// Zero-cost validation builder pattern
pub struct ValidationBuilder {
    errors: Vec<String>,
}

impl ValidationBuilder {
    /// Create new validation builder
    #[inline(always)]
    pub fn new() -> Self {
        Self {
            errors: Vec::new(),
        }
    }
    
    /// Add validation rule
    #[inline(always)]
    pub fn validate(mut self, condition: bool, message: &str) -> Self {
        if !condition {
            self.errors.push(message.to_string());
        }
        self
    }
    
    /// Finalize validation
    #[inline(always)]
    pub fn build(self) -> Result<()> {
        if self.errors.is_empty() {
            Ok(())
        } else {
            Err(validation_error!(self.errors.join(", ")))
        }
    }
}

impl Default for ValidationBuilder {
    #[inline(always)]
    fn default() -> Self {
        Self::new()
    }
}

/// Macro for compile-time validation
#[macro_export]
macro_rules! validate {
    ($condition:expr, $message:expr) => {
        if !($condition) {
            return Err($crate::validation_error!($message));
        }
    };
}

/// Macro for multiple validations
#[macro_export]
macro_rules! validate_all {
    ($($condition:expr => $message:expr),* $(,)?) => {
        $crate::utils::validation::ValidationBuilder::new()
            $(.validate($condition, $message))*
            .build()?;
    };
}

/// Extension trait for string validation
pub trait ValidationExt {
    /// Check if string is a valid email
    fn is_valid_email(&self) -> bool;
}

impl ValidationExt for str {
    #[inline(always)]
    fn is_valid_email(&self) -> bool {
        validate_email(self).is_ok()
    }
}

impl ValidationExt for String {
    #[inline(always)]
    fn is_valid_email(&self) -> bool {
        self.as_str().is_valid_email()
    }
}