pub mod auth;
pub mod db;
pub mod error;
pub mod handlers;
pub mod models;

use axum::{
    middleware,
    routing::{get, post, put},
    Router,
};
use sqlx::SqlitePool;
use tower_http::cors::{Any, CorsLayer};

pub fn build_router(pool: SqlitePool) -> Router {
    let cors = CorsLayer::new()
        .allow_origin(Any)
        .allow_methods(Any)
        .allow_headers(Any);

    let protected = Router::new()
        .route(
            "/api/boards",
            get(handlers::list_boards).post(handlers::create_board),
        )
        .route(
            "/api/boards/{id}",
            get(handlers::get_board)
                .put(handlers::update_board)
                .delete(handlers::delete_board),
        )
        .route(
            "/api/boards/{board_id}/columns",
            post(handlers::create_column),
        )
        .route(
            "/api/columns/{id}",
            put(handlers::update_column).delete(handlers::delete_column),
        )
        .route(
            "/api/columns/{column_id}/cards",
            post(handlers::create_card),
        )
        .route(
            "/api/cards/{id}",
            put(handlers::update_card).delete(handlers::delete_card),
        )
        .route(
            "/api/boards/{board_id}/sprints",
            get(handlers::list_sprints).post(handlers::create_sprint),
        )
        .route(
            "/api/sprints/{id}",
            put(handlers::update_sprint).delete(handlers::delete_sprint),
        )
        .route(
            "/api/cards/{card_id}/subtasks",
            post(handlers::create_subtask),
        )
        .route(
            "/api/subtasks/{id}",
            put(handlers::update_subtask).delete(handlers::delete_subtask),
        )
        .route(
            "/api/boards/{id}/share",
            post(handlers::enable_share_link).delete(handlers::revoke_share_link),
        )
        .route(
            "/api/boards/{id}/members",
            get(handlers::list_board_members).post(handlers::add_board_member),
        )
        .route(
            "/api/boards/{id}/members/{user_id}",
            put(handlers::update_board_member_role).delete(handlers::remove_board_member),
        )
        .layer(middleware::from_fn_with_state(pool.clone(), auth::require_auth));

    Router::new()
        .route("/health", get(handlers::health))
        .route(
            "/api/public/boards/{share_token}",
            get(handlers::get_public_board),
        )
        .route("/api/auth/register", post(auth::register))
        .route("/api/auth/login", post(auth::login))
        .route("/api/auth/me", get(auth::me))
        .route("/api/auth/profile", put(auth::update_profile))
        .route("/api/auth/logout", post(auth::logout))
        .merge(protected)
        .layer(cors)
        .with_state(pool)
}
