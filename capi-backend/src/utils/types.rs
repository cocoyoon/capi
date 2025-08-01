//! Zero-cost type definitions and aliases

use serde::{Deserialize, Serialize};
use smallvec::SmallVec;
use string_cache::DefaultAtom;

/// Zero-cost ticker type using string interning
pub type Ticker = DefaultAtom;

/// Zero-cost decimal type for financial calculations
pub type Decimal = rust_decimal::Decimal;

/// Memory-efficient asset collection (up to 8 items on stack)
pub type AssetList<T> = SmallVec<[T; 8]>;

/// Memory-efficient price list (up to 16 items on stack)
pub type PriceList<T> = SmallVec<[T; 16]>;

/// Compile-time validated subscription tiers
#[derive(Debug, Clone, Copy, PartialEq, Eq, Serialize, Deserialize, sqlx::Type)]
#[sqlx(type_name = "text", rename_all = "lowercase")]
pub enum SubscriptionTier {
    Free,
    Pro,
}

impl SubscriptionTier {
    /// Zero-cost tier validation
    #[inline(always)]
    pub const fn is_pro(self) -> bool {
        matches!(self, Self::Pro)
    }

    /// Zero-cost tier name
    #[inline(always)]
    pub const fn as_str(self) -> &'static str {
        match self {
            Self::Free => "free",
            Self::Pro => "pro",
        }
    }
}

/// Asset type enumeration with compile-time dispatch
#[derive(Debug, Clone, Copy, PartialEq, Eq, Serialize, Deserialize)]
pub enum AssetCategory {
    Stock,
    Crypto,
    Custom,
}

impl AssetCategory {
    /// Zero-cost category validation
    #[inline(always)]
    pub fn from_str(s: &str) -> Option<Self> {
        match s {
            "stock" => Some(Self::Stock),
            "crypto" => Some(Self::Crypto),
            "custom" => Some(Self::Custom),
            _ => None,
        }
    }

    /// Zero-cost category name
    #[inline(always)]
    pub const fn as_str(self) -> &'static str {
        match self {
            Self::Stock => "stock",
            Self::Crypto => "crypto",
            Self::Custom => "custom",
        }
    }
}

/// Phantom type for compile-time authentication state
pub struct Authenticated;
pub struct Unauthenticated;

/// Zero-cost wrapper for user context
#[derive(Debug, Clone)]
pub struct UserContext<State = Unauthenticated> {
    pub user_id: Option<uuid::Uuid>,
    pub subscription_tier: Option<SubscriptionTier>,
    _phantom: std::marker::PhantomData<State>,
}

impl UserContext<Unauthenticated> {
    /// Create unauthenticated context
    #[inline(always)]
    pub const fn new() -> Self {
        Self {
            user_id: None,
            subscription_tier: None,
            _phantom: std::marker::PhantomData,
        }
    }

    /// Authenticate user with zero-cost state transition
    #[inline(always)]
    pub fn authenticate(
        self,
        user_id: uuid::Uuid,
        subscription_tier: SubscriptionTier,
    ) -> UserContext<Authenticated> {
        UserContext {
            user_id: Some(user_id),
            subscription_tier: Some(subscription_tier),
            _phantom: std::marker::PhantomData,
        }
    }
}

impl UserContext<Authenticated> {
    /// Zero-cost access to authenticated user ID
    #[inline(always)]
    pub fn user_id(&self) -> uuid::Uuid {
        self.user_id.expect("Authenticated context must have user_id")
    }

    /// Zero-cost access to subscription tier
    #[inline(always)]
    pub fn subscription_tier(&self) -> SubscriptionTier {
        self.subscription_tier
            .expect("Authenticated context must have subscription_tier")
    }

    /// Zero-cost PRO access check
    #[inline(always)]
    pub fn is_pro(&self) -> bool {
        self.subscription_tier().is_pro()
    }
}

/// Compile-time validated page parameters
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub struct PageParams {
    pub page: usize,
    pub size: usize,
}

impl PageParams {
    /// Create validated page parameters
    #[inline(always)]
    pub const fn new(page: usize, size: usize) -> Self {
        let validated_size = if size > 100 { 100 } else if size == 0 { 20 } else { size };
        
        Self {
            page,
            size: validated_size,
        }
    }

    /// Zero-cost offset calculation
    #[inline(always)]
    pub const fn offset(self) -> usize {
        self.page.saturating_sub(1) * self.size
    }

    /// Zero-cost limit calculation
    #[inline(always)]
    pub const fn limit(self) -> usize {
        self.size
    }
}