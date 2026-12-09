use axum::{
    body::Body,
    http::{Request, StatusCode},
};
use flowboards_api::{
    build_router,
    db::init_db,
    models::{AuthResponse, Board, CardItem},
};
use http_body_util::BodyExt;
use serde_json::json;
use tower::ServiceExt;

#[tokio::test]
async fn full_rest_crud_flow_with_auth() {
    let pool = init_db("sqlite::memory:").await.unwrap();
    let app = build_router(pool);

    // 1. GET /health (public)
    let res = app
        .clone()
        .oneshot(Request::builder().uri("/health").body(Body::empty()).unwrap())
        .await
        .unwrap();
    assert_eq!(res.status(), StatusCode::OK);

    // 2. GET /api/boards without token -> 401
    let res = app
        .clone()
        .oneshot(
            Request::builder()
                .uri("/api/boards")
                .body(Body::empty())
                .unwrap(),
        )
        .await
        .unwrap();
    assert_eq!(res.status(), StatusCode::UNAUTHORIZED);

    // 3. POST /api/auth/register
    let res = app
        .clone()
        .oneshot(
            Request::builder()
                .method("POST")
                .uri("/api/auth/register")
                .header("content-type", "application/json")
                .body(Body::from(
                    json!({
                        "name": "Jay",
                        "email": "jay@example.com",
                        "password": "secret123"
                    })
                    .to_string(),
                ))
                .unwrap(),
        )
        .await
        .unwrap();
    assert_eq!(res.status(), StatusCode::CREATED);
    let body = res.into_body().collect().await.unwrap().to_bytes();
    let auth: AuthResponse = serde_json::from_slice(&body).unwrap();
    assert_eq!(auth.user.email, "jay@example.com");
    let bearer = format!("Bearer {}", auth.token);

    // 4. GET /api/boards (authenticated)
    let res = app
        .clone()
        .oneshot(
            Request::builder()
                .uri("/api/boards")
                .header("authorization", &bearer)
                .body(Body::empty())
                .unwrap(),
        )
        .await
        .unwrap();
    assert_eq!(res.status(), StatusCode::OK);
    let body = res.into_body().collect().await.unwrap().to_bytes();
    let boards: Vec<Board> = serde_json::from_slice(&body).unwrap();
    assert_eq!(boards.len(), 1);
    assert_eq!(boards[0].columns.len(), 4);

    // 5. POST /api/boards with custom emoji & description
    let res = app
        .clone()
        .oneshot(
            Request::builder()
                .method("POST")
                .uri("/api/boards")
                .header("authorization", &bearer)
                .header("content-type", "application/json")
                .body(Body::from(
                    json!({
                        "title": "API Test Board",
                        "description": "Testing",
                        "icon": "🚀"
                    })
                    .to_string(),
                ))
                .unwrap(),
        )
        .await
        .unwrap();
    assert_eq!(res.status(), StatusCode::CREATED);
    let body = res.into_body().collect().await.unwrap().to_bytes();
    let created_board: Board = serde_json::from_slice(&body).unwrap();
    assert_eq!(created_board.title, "API Test Board");
    assert_eq!(created_board.icon, "🚀");
    assert_eq!(created_board.columns.len(), 4);

    let col_a = &created_board.columns[0].id;
    let col_b = &created_board.columns[1].id;

    // 6. POST /api/columns/{column_id}/cards
    let res = app
        .clone()
        .oneshot(
            Request::builder()
                .method("POST")
                .uri(format!("/api/columns/{col_a}/cards"))
                .header("authorization", &bearer)
                .header("content-type", "application/json")
                .body(Body::from(
                    json!({
                        "title": "Build Rust Endpoint",
                        "description": "With Axum",
                        "priority": "high",
                        "story_points": 5,
                        "labels": ["rust", "api"]
                    })
                    .to_string(),
                ))
                .unwrap(),
        )
        .await
        .unwrap();
    assert_eq!(res.status(), StatusCode::CREATED);
    let body = res.into_body().collect().await.unwrap().to_bytes();
    let created_card: CardItem = serde_json::from_slice(&body).unwrap();
    assert_eq!(created_card.column_id, *col_a);
    assert_eq!(created_card.story_points, Some(5));

    // 7. PUT /api/cards/{id}
    let res = app
        .clone()
        .oneshot(
            Request::builder()
                .method("PUT")
                .uri(format!("/api/cards/{}", created_card.id))
                .header("authorization", &bearer)
                .header("content-type", "application/json")
                .body(Body::from(
                    json!({
                        "column_id": col_b,
                        "title": "Build Rust Endpoint (Moved)",
                        "description": "Done!",
                        "priority": "urgent",
                        "story_points": 5,
                        "labels": ["rust"],
                        "position": 0
                    })
                    .to_string(),
                ))
                .unwrap(),
        )
        .await
        .unwrap();
    assert_eq!(res.status(), StatusCode::OK);

    // 8. DELETE /api/cards/{id} & DELETE /api/boards/{id}
    let res = app
        .clone()
        .oneshot(
            Request::builder()
                .method("DELETE")
                .uri(format!("/api/cards/{}", created_card.id))
                .header("authorization", &bearer)
                .body(Body::empty())
                .unwrap(),
        )
        .await
        .unwrap();
    assert_eq!(res.status(), StatusCode::NO_CONTENT);

    let res = app
        .oneshot(
            Request::builder()
                .method("DELETE")
                .uri(format!("/api/boards/{}", created_board.id))
                .header("authorization", &bearer)
                .body(Body::empty())
                .unwrap(),
        )
        .await
        .unwrap();
    assert_eq!(res.status(), StatusCode::NO_CONTENT);
}
