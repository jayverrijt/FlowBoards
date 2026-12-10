use argon2::{
    password_hash::{PasswordHash, PasswordHasher, PasswordVerifier, SaltString},
    Argon2,
};
use axum::{
    extract::{Request, State},
    http::{header, StatusCode},
    middleware::Next,
    response::Response,
    Json,
};
use chrono::Utc;
use sqlx::{FromRow, SqlitePool};
use uuid::Uuid;

use crate::{
    error::AppError,
    models::{AuthResponse, LoginRequest, RegisterRequest, UpdateProfileRequest, User},
};

#[derive(Debug, FromRow)]
struct UserRow {
    id: String,
    name: String,
    email: String,
    password_hash: String,
    avatar_url: String,
    created_at: String,
}

impl From<UserRow> for User {
    fn from(r: UserRow) -> Self {
        Self {
            id: r.id,
            name: r.name,
            email: r.email,
            avatar_url: r.avatar_url,
            created_at: r.created_at,
        }
    }
}

fn extract_bearer_token(req_headers: &axum::http::HeaderMap) -> Option<String> {
    let auth = req_headers.get(header::AUTHORIZATION)?.to_str().ok()?;
    auth.strip_prefix("Bearer ").map(|t| t.trim().to_string())
}

pub async fn require_auth(
    State(pool): State<SqlitePool>,
    mut req: Request,
    next: Next,
) -> Result<Response, AppError> {
    let token = extract_bearer_token(req.headers())
        .ok_or_else(|| AppError::Unauthorized("Missing Authorization Bearer token".to_string()))?;

    let row: Option<UserRow> = sqlx::query_as(
        "SELECT u.id, u.name, u.email, u.password_hash, u.avatar_url, u.created_at
         FROM sessions s
         JOIN users u ON u.id = s.user_id
         WHERE s.token = ?",
    )
    .bind(&token)
    .fetch_optional(&pool)
    .await?;

    let user = row.ok_or_else(|| AppError::Unauthorized("Invalid or expired token".to_string()))?;
    req.extensions_mut().insert(User::from(user));

    Ok(next.run(req).await)
}

pub async fn register(
    State(pool): State<SqlitePool>,
    Json(payload): Json<RegisterRequest>,
) -> Result<(StatusCode, Json<AuthResponse>), AppError> {
    let name = payload.name.trim();
    let email = payload.email.trim().to_lowercase();
    if name.is_empty() || email.is_empty() || payload.password.len() < 6 {
        return Err(AppError::BadRequest(
            "Name, valid email, and password (min 6 chars) are required".to_string(),
        ));
    }

    let existing: Option<(String,)> = sqlx::query_as("SELECT id FROM users WHERE email = ?")
        .bind(&email)
        .fetch_optional(&pool)
        .await?;
    if existing.is_some() {
        return Err(AppError::BadRequest("Email is already registered".to_string()));
    }

    let salt = SaltString::encode_b64(Uuid::new_v4().as_bytes())
        .map_err(|e| AppError::Internal(e.to_string()))?;
    let password_hash = Argon2::default()
        .hash_password(payload.password.as_bytes(), &salt)
        .map_err(|e| AppError::Internal(e.to_string()))?
        .to_string();

    let user_id = Uuid::new_v4().to_string();
    let now = Utc::now().to_rfc3339();
    let token = Uuid::new_v4().to_string();
    let avatar_url = payload.avatar_url.trim().to_string();

    sqlx::query(
        "INSERT INTO users (id, name, email, password_hash, avatar_url, created_at) VALUES (?, ?, ?, ?, ?, ?)",
    )
    .bind(&user_id)
    .bind(name)
    .bind(&email)
    .bind(&password_hash)
    .bind(&avatar_url)
    .bind(&now)
    .execute(&pool)
    .await?;

    sqlx::query("INSERT INTO sessions (token, user_id, created_at) VALUES (?, ?, ?)")
        .bind(&token)
        .bind(&user_id)
        .bind(&now)
        .execute(&pool)
        .await?;

    Ok((
        StatusCode::CREATED,
        Json(AuthResponse {
            token,
            user: User {
                id: user_id,
                name: name.to_string(),
                email,
                avatar_url,
                created_at: now,
            },
        }),
    ))
}

pub async fn login(
    State(pool): State<SqlitePool>,
    Json(payload): Json<LoginRequest>,
) -> Result<Json<AuthResponse>, AppError> {
    let email = payload.email.trim().to_lowercase();
    let row: UserRow = sqlx::query_as(
        "SELECT id, name, email, password_hash, avatar_url, created_at FROM users WHERE email = ?",
    )
    .bind(&email)
    .fetch_optional(&pool)
    .await?
    .ok_or_else(|| AppError::Unauthorized("Invalid email or password".to_string()))?;

    let parsed = PasswordHash::new(&row.password_hash)
        .map_err(|e| AppError::Internal(e.to_string()))?;
    Argon2::default()
        .verify_password(payload.password.as_bytes(), &parsed)
        .map_err(|_| AppError::Unauthorized("Invalid email or password".to_string()))?;

    let token = Uuid::new_v4().to_string();
    let now = Utc::now().to_rfc3339();
    sqlx::query("INSERT INTO sessions (token, user_id, created_at) VALUES (?, ?, ?)")
        .bind(&token)
        .bind(&row.id)
        .bind(&now)
        .execute(&pool)
        .await?;

    Ok(Json(AuthResponse {
        token,
        user: User::from(row),
    }))
}

pub async fn me(
    State(pool): State<SqlitePool>,
    headers: axum::http::HeaderMap,
) -> Result<Json<User>, AppError> {
    let token = extract_bearer_token(&headers)
        .ok_or_else(|| AppError::Unauthorized("Missing Authorization Bearer token".to_string()))?;

    let row: UserRow = sqlx::query_as(
        "SELECT u.id, u.name, u.email, u.password_hash, u.avatar_url, u.created_at
         FROM sessions s
         JOIN users u ON u.id = s.user_id
         WHERE s.token = ?",
    )
    .bind(&token)
    .fetch_optional(&pool)
    .await?
    .ok_or_else(|| AppError::Unauthorized("Invalid or expired token".to_string()))?;

    Ok(Json(User::from(row)))
}

pub async fn update_profile(
    State(pool): State<SqlitePool>,
    headers: axum::http::HeaderMap,
    Json(payload): Json<UpdateProfileRequest>,
) -> Result<Json<User>, AppError> {
    let token = extract_bearer_token(&headers)
        .ok_or_else(|| AppError::Unauthorized("Missing Authorization Bearer token".to_string()))?;

    let name = payload.name.trim();
    if name.is_empty() {
        return Err(AppError::BadRequest("Name cannot be empty".to_string()));
    }

    let current: UserRow = sqlx::query_as(
        "SELECT u.id, u.name, u.email, u.password_hash, u.avatar_url, u.created_at
         FROM sessions s
         JOIN users u ON u.id = s.user_id
         WHERE s.token = ?",
    )
    .bind(&token)
    .fetch_optional(&pool)
    .await?
    .ok_or_else(|| AppError::Unauthorized("Invalid or expired token".to_string()))?;

    let avatar_url = payload.avatar_url.trim().to_string();
    sqlx::query("UPDATE users SET name = ?, avatar_url = ? WHERE id = ?")
        .bind(name)
        .bind(&avatar_url)
        .bind(&current.id)
        .execute(&pool)
        .await?;

    Ok(Json(User {
        id: current.id,
        name: name.to_string(),
        email: current.email,
        avatar_url,
        created_at: current.created_at,
    }))
}

pub async fn logout(
    State(pool): State<SqlitePool>,
    headers: axum::http::HeaderMap,
) -> Result<StatusCode, AppError> {
    if let Some(token) = extract_bearer_token(&headers) {
        sqlx::query("DELETE FROM sessions WHERE token = ?")
            .bind(&token)
            .execute(&pool)
            .await?;
    }
    Ok(StatusCode::NO_CONTENT)
}
