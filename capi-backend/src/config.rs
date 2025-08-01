//! Configuration management

use std::sync::OnceLock;

pub struct Config {
    pub host: String,
    pub port: u16,
    pub pyth_hermes_url: String,
    pub database: DatabaseConfig,
}

#[derive(Debug, Clone)]
pub struct DatabaseConfig {
    pub url: String,
    pub max_connections: u32,
    pub connection_timeout: u64,
    pub pool_timeout: u64,
}

static CONFIG: OnceLock<Config> = OnceLock::new();

impl Config {
    pub fn init() -> Result<(), Box<dyn std::error::Error>> {
        dotenvy::dotenv().ok();
        
        let config = Config {
            host: std::env::var("HOST").unwrap_or_else(|_| "127.0.0.1".to_string()),
            port: std::env::var("PORT")
                .unwrap_or_else(|_| "8080".to_string())
                .parse()?,
            pyth_hermes_url: std::env::var("PYTH_HERMES_URL")
                .unwrap_or_else(|_| "https://hermes.pyth.network".to_string()),
            database: DatabaseConfig {
                url: std::env::var("DATABASE_URL")
                    .unwrap_or_else(|_| "postgresql://username:password@localhost/capi_db".to_string()),
                max_connections: std::env::var("MAX_CONNECTIONS")
                    .unwrap_or_else(|_| "10".to_string())
                    .parse()?,
                connection_timeout: std::env::var("CONNECTION_TIMEOUT")
                    .unwrap_or_else(|_| "30".to_string())
                    .parse()?,
                pool_timeout: std::env::var("POOL_TIMEOUT")
                    .unwrap_or_else(|_| "30".to_string())
                    .parse()?,
            }
        };
        
        CONFIG.set(config).map_err(|_| "Config already initialized")?;
        Ok(())
    }
    
    pub fn get() -> &'static Config {
        CONFIG.get().expect("Config not initialized")
    }
    
    pub fn server_address(&self) -> String {
        format!("{}:{}", self.host, self.port)
    }
}