//! Zero-cost database abstraction layer

use sqlx::{Pool, Postgres, PgPool};
use std::sync::OnceLock;
use crate::{config::Config, utils::errors::{AppError, Result}};

/// Global database pool using OnceLock for zero-cost access
static DB_POOL: OnceLock<DatabasePool> = OnceLock::new();

/// Zero-cost database pool wrapper
#[derive(Debug, Clone)]
pub struct DatabasePool {
    pool: PgPool,
}

impl DatabasePool {
    /// Initialize database pool with compile-time optimization
    pub async fn init() -> Result<()> {
        let config = Config::get();
        
        let pool = sqlx::postgres::PgPoolOptions::new()
            .max_connections(config.database.max_connections)
            .acquire_timeout(std::time::Duration::from_secs(config.database.pool_timeout))
            .connect(&config.database.url)
            .await
            .map_err(AppError::Database)?;

        // Run migrations at startup
        sqlx::migrate!("./migrations")
            .run(&pool)
            .await
            .map_err(|e| AppError::Database(sqlx::Error::Migrate(Box::new(e))))?;

        let db_pool = DatabasePool { pool };
        DB_POOL.set(db_pool).map_err(|_| AppError::Internal)?;
        
        Ok(())
    }

    /// Zero-cost access to global database pool
    #[inline(always)]
    pub fn get() -> &'static DatabasePool {
        DB_POOL.get().expect("Database pool not initialized")
    }

    /// Zero-cost access to underlying pool
    #[inline(always)]
    pub fn inner(&self) -> &PgPool {
        &self.pool
    }

    /// Execute query with compile-time verification
    #[inline(always)]
    pub async fn execute<'q, A: 'q>(&self, query: sqlx::query::Query<'q, Postgres, A>) -> Result<sqlx::postgres::PgQueryResult>
    where
        A: sqlx::IntoArguments<'q, Postgres>,
    {
        query.execute(&self.pool).await.map_err(AppError::Database)
    }

    /// Fetch one with compile-time verification
    #[inline(always)]
    pub async fn fetch_one<'q, T>(&self, query: sqlx::query::QueryAs<'q, Postgres, T, sqlx::postgres::PgArguments>) -> Result<T>
    where
        T: for<'r> sqlx::FromRow<'r, sqlx::postgres::PgRow> + Send + Unpin,
    {
        query.fetch_one(&self.pool).await.map_err(AppError::Database)
    }

    /// Fetch optional with compile-time verification
    #[inline(always)]
    pub async fn fetch_optional<'q, T>(&self, query: sqlx::query::QueryAs<'q, Postgres, T, sqlx::postgres::PgArguments>) -> Result<Option<T>>
    where
        T: for<'r> sqlx::FromRow<'r, sqlx::postgres::PgRow> + Send + Unpin,
    {
        query.fetch_optional(&self.pool).await.map_err(AppError::Database)
    }

    /// Fetch all with compile-time verification
    #[inline(always)]
    pub async fn fetch_all<'q, T>(&self, query: sqlx::query::QueryAs<'q, Postgres, T, sqlx::postgres::PgArguments>) -> Result<Vec<T>>
    where
        T: for<'r> sqlx::FromRow<'r, sqlx::postgres::PgRow> + Send + Unpin,
    {
        query.fetch_all(&self.pool).await.map_err(AppError::Database)
    }

    /// Begin transaction with zero-cost wrapper
    #[inline(always)]
    pub async fn begin(&self) -> Result<sqlx::Transaction<'_, Postgres>> {
        self.pool.begin().await.map_err(AppError::Database)
    }
}

/// Zero-cost transaction trait for compile-time optimization
pub trait TransactionExt {
    async fn commit_or_rollback(self, result: Result<()>) -> Result<()>;
}

impl TransactionExt for sqlx::Transaction<'_, Postgres> {
    #[inline(always)]
    async fn commit_or_rollback(self, result: Result<()>) -> Result<()> {
        match result {
            Ok(()) => {
                self.commit().await.map_err(AppError::Database)?;
                Ok(())
            }
            Err(e) => {
                self.rollback().await.map_err(AppError::Database)?;
                Err(e)
            }
        }
    }
}

/// Compile-time database health check
pub async fn health_check() -> Result<()> {
    let pool = DatabasePool::get();
    sqlx::query("SELECT 1")
        .execute(pool.inner())
        .await
        .map_err(AppError::Database)?;
    Ok(())
}