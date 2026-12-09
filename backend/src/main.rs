use std::env;

use flowboards_api::{build_router, db::init_db};
use tokio::net::TcpListener;

#[tokio::main]
async fn main() {
    let database_url =
        env::var("DATABASE_URL").unwrap_or_else(|_| "sqlite:flowboards.db?mode=rwc".to_string());
    let port = env::var("PORT").unwrap_or_else(|_| "3000".to_string());

    let pool = init_db(&database_url)
        .await
        .expect("Failed to initialize SQLite database");

    let app = build_router(pool);
    let addr = format!("0.0.0.0:{port}");
    let listener = TcpListener::bind(&addr)
        .await
        .expect("Failed to bind TCP listener");

    println!("FlowBoards Rust API listening on http://localhost:{port}");

    axum::serve(listener, app)
        .await
        .expect("Server error");
}
