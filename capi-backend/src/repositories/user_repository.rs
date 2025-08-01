//! User repository for database operations

use sqlx::{query, query_as};
use uuid::Uuid;
use crate::{
    database::DatabasePool,
    models::user::{User, CreateUserRequest},
    utils::errors::{AppError, Result},
};

pub struct UserRepository;

impl UserRepository {
    /// Create a new user
    pub async fn create(request: CreateUserRequest) -> Result<User> {
        let db = DatabasePool::get();
        
        let user = sqlx::query_as::<_, User>(
            r#"
            INSERT INTO users (email, password_hash, subscription_tier)
            VALUES ($1, $2, $3)
            RETURNING id, email, password_hash, subscription_tier, created_at, updated_at
            "#,
        )
        .bind(request.email)
        .bind(bcrypt::hash(&request.password, bcrypt::DEFAULT_COST).map_err(AppError::Bcrypt)?)
        .bind("free")
        .fetch_one(db.inner())
        .await
        .map_err(|err| {
            if err.to_string().contains("duplicate key") {
                AppError::BadRequest { message: "Email already exists".to_string() }
            } else {
                AppError::Database(err)
            }
        })?;

        Ok(user)
    }

    /// Find user by email
    pub async fn find_by_email(email: &str) -> Result<Option<User>> {
        let db = DatabasePool::get();
        
        let user = sqlx::query_as::<_, User>(
            r#"
            SELECT id, email, password_hash, subscription_tier, created_at, updated_at
            FROM users
            WHERE email = $1
            "#,
        )
        .bind(email)
        .fetch_optional(db.inner())
        .await
        .map_err(AppError::Database)?;

        Ok(user)
    }

    /// Find user by ID
    pub async fn find_by_id(user_id: Uuid) -> Result<Option<User>> {
        let db = DatabasePool::get();
        
        let user = sqlx::query_as::<_, User>(
            r#"
            SELECT id, email, password_hash, subscription_tier, created_at, updated_at
            FROM users
            WHERE id = $1
            "#,
        )
        .bind(user_id)
        .fetch_optional(db.inner())
        .await
        .map_err(AppError::Database)?;

        Ok(user)
    }

    /// Update user subscription tier
    pub async fn update_subscription_tier(user_id: Uuid, tier: &str) -> Result<User> {
        let db = DatabasePool::get();
        
        let user = sqlx::query_as::<_, User>(
            r#"
            UPDATE users 
            SET subscription_tier = $1, updated_at = NOW()
            WHERE id = $2
            RETURNING id, email, password_hash, subscription_tier, created_at, updated_at
            "#,
        )
        .bind(tier)
        .bind(user_id)
        .fetch_one(db.inner())
        .await
        .map_err(AppError::Database)?;

        Ok(user)
    }

    /// Delete user
    pub async fn delete(user_id: Uuid) -> Result<()> {
        let db = DatabasePool::get();
        
        let result = sqlx::query(
            "DELETE FROM users WHERE id = $1",
        )
        .bind(user_id)
        .execute(db.inner())
        .await
        .map_err(AppError::Database)?;

        if result.rows_affected() == 0 {
            return Err(AppError::NotFound);
        }

        Ok(())
    }
}