use axum::{
    extract::{Extension, Path, State},
    http::StatusCode,
    Json,
};
use chrono::Utc;
use sqlx::{FromRow, SqlitePool};
use uuid::Uuid;

use crate::{
    error::AppError,
    models::{
        AddBoardMemberRequest, Board, BoardColumn, BoardMember, CardItem, CreateBoardRequest,
        CreateCardRequest, CreateColumnRequest, CreateSprintRequest, CreateSubtaskRequest,
        ShareLinkResponse, Sprint, Subtask, UpdateBoardMemberRoleRequest, UpdateBoardRequest,
        UpdateCardRequest, UpdateColumnRequest, UpdateSprintRequest, UpdateSubtaskRequest, User,
    },
};

#[derive(Debug, FromRow)]
struct BoardRow {
    id: String,
    owner_id: String,
    title: String,
    description: String,
    icon: String,
    theme_hex: String,
    share_token: Option<String>,
    created_at: String,
}

#[derive(Debug, FromRow)]
struct ColumnRow {
    id: String,
    board_id: String,
    title: String,
    position: i64,
}

#[derive(Debug, FromRow)]
struct SprintRow {
    id: String,
    board_id: String,
    name: String,
    goal: String,
    status: String,
    start_date: Option<String>,
    end_date: Option<String>,
    created_at: String,
}

impl From<SprintRow> for Sprint {
    fn from(r: SprintRow) -> Self {
        Self {
            id: r.id,
            board_id: r.board_id,
            name: r.name,
            goal: r.goal,
            status: r.status,
            start_date: r.start_date,
            end_date: r.end_date,
            created_at: r.created_at,
        }
    }
}

#[derive(Debug, FromRow)]
struct SubtaskRow {
    id: String,
    card_id: String,
    title: String,
    completed: i64,
    position: i64,
}

#[derive(Debug, FromRow)]
struct UserSummaryRow {
    id: String,
    name: String,
    email: String,
    avatar_url: String,
    created_at: String,
}

impl From<UserSummaryRow> for User {
    fn from(r: UserSummaryRow) -> Self {
        Self {
            id: r.id,
            name: r.name,
            email: r.email,
            avatar_url: r.avatar_url,
            created_at: r.created_at,
        }
    }
}

#[derive(Debug, FromRow)]
struct CardRow {
    id: String,
    column_id: String,
    sprint_id: Option<String>,
    item_key: String,
    item_type: String,
    title: String,
    description: String,
    priority: String,
    story_points: Option<i64>,
    labels_json: String,
    position: i64,
    created_at: String,
    updated_at: String,
}

async fn load_subtask_assignees(
    pool: &SqlitePool,
    subtask_id: &str,
) -> Result<Vec<User>, AppError> {
    let rows: Vec<UserSummaryRow> = sqlx::query_as(
        "SELECT u.id, u.name, u.email, u.avatar_url, u.created_at
         FROM subtask_assignees sa
         JOIN users u ON u.id = sa.user_id
         WHERE sa.subtask_id = ?
         ORDER BY u.name ASC",
    )
    .bind(subtask_id)
    .fetch_all(pool)
    .await?;
    Ok(rows.into_iter().map(User::from).collect())
}

async fn load_card_assignees(pool: &SqlitePool, card_id: &str) -> Result<Vec<User>, AppError> {
    let rows: Vec<UserSummaryRow> = sqlx::query_as(
        "SELECT u.id, u.name, u.email, u.avatar_url, u.created_at
         FROM card_assignees ca
         JOIN users u ON u.id = ca.user_id
         WHERE ca.card_id = ?
         ORDER BY u.name ASC",
    )
    .bind(card_id)
    .fetch_all(pool)
    .await?;
    Ok(rows.into_iter().map(User::from).collect())
}

async fn load_card_with_subtasks(pool: &SqlitePool, row: CardRow) -> Result<CardItem, AppError> {
    let subtask_rows: Vec<SubtaskRow> = sqlx::query_as(
        "SELECT id, card_id, title, completed, position FROM subtasks WHERE card_id = ? ORDER BY position ASC",
    )
    .bind(&row.id)
    .fetch_all(pool)
    .await?;

    let mut subtasks = Vec::with_capacity(subtask_rows.len());
    for s in subtask_rows {
        let assignees = load_subtask_assignees(pool, &s.id).await?;
        subtasks.push(Subtask {
            id: s.id,
            card_id: s.card_id,
            title: s.title,
            completed: s.completed != 0,
            position: s.position,
            assignees,
        });
    }

    let assignees = load_card_assignees(pool, &row.id).await?;
    let labels = serde_json::from_str::<Vec<String>>(&row.labels_json).unwrap_or_default();

    Ok(CardItem {
        id: row.id,
        column_id: row.column_id,
        sprint_id: row.sprint_id,
        item_key: row.item_key,
        item_type: row.item_type,
        title: row.title,
        description: row.description,
        priority: row.priority,
        story_points: row.story_points,
        labels,
        subtasks,
        assignees,
        position: row.position,
        created_at: row.created_at,
        updated_at: row.updated_at,
    })
}

pub async fn health() -> StatusCode {
    StatusCode::OK
}

#[derive(Debug, FromRow)]
struct MemberRow {
    user_id: String,
    name: String,
    email: String,
    avatar_url: String,
    role: String,
}

async fn load_board_members_list(
    pool: &SqlitePool,
    board_row: &BoardRow,
) -> Result<Vec<BoardMember>, AppError> {
    let mut members = Vec::new();
    if !board_row.owner_id.is_empty() {
        if let Some(owner) = sqlx::query_as::<_, UserSummaryRow>(
            "SELECT id, name, email, avatar_url, created_at FROM users WHERE id = ?",
        )
        .bind(&board_row.owner_id)
        .fetch_optional(pool)
        .await?
        {
            members.push(BoardMember {
                user_id: owner.id,
                name: owner.name,
                email: owner.email,
                avatar_url: owner.avatar_url,
                role: "owner".to_string(),
            });
        }
    }

    let shared_rows: Vec<MemberRow> = sqlx::query_as(
        "SELECT bm.user_id, u.name, u.email, u.avatar_url, bm.role
         FROM board_members bm
         JOIN users u ON u.id = bm.user_id
         WHERE bm.board_id = ?
         ORDER BY bm.created_at ASC",
    )
    .bind(&board_row.id)
    .fetch_all(pool)
    .await?;

    for r in shared_rows {
        if !members.iter().any(|m| m.user_id == r.user_id) {
            members.push(BoardMember {
                user_id: r.user_id,
                name: r.name,
                email: r.email,
                avatar_url: r.avatar_url,
                role: r.role,
            });
        }
    }

    Ok(members)
}

async fn load_board_by_id(
    pool: &SqlitePool,
    board_id: &str,
    viewer_user_id: Option<&str>,
) -> Result<Board, AppError> {
    let board_row: BoardRow = sqlx::query_as(
        "SELECT id, owner_id, title, description, icon, theme_hex, share_token, created_at FROM boards WHERE id = ?",
    )
    .bind(board_id)
    .fetch_optional(pool)
    .await?
    .ok_or_else(|| AppError::NotFound(format!("Board {board_id} not found")))?;

    let role = if let Some(uid) = viewer_user_id {
        if board_row.owner_id == uid {
            "owner".to_string()
        } else {
            let member_role: Option<(String,)> = sqlx::query_as(
                "SELECT role FROM board_members WHERE board_id = ? AND user_id = ?",
            )
            .bind(&board_row.id)
            .bind(uid)
            .fetch_optional(pool)
            .await?;
            member_role
                .map(|r| r.0)
                .ok_or_else(|| AppError::NotFound(format!("Board {board_id} not found")))?
        }
    } else {
        "viewer".to_string()
    };

    let col_rows: Vec<ColumnRow> = sqlx::query_as(
        "SELECT id, board_id, title, position FROM columns WHERE board_id = ? ORDER BY position ASC",
    )
    .bind(&board_row.id)
    .fetch_all(pool)
    .await?;

    let sprint_rows: Vec<SprintRow> = sqlx::query_as(
        "SELECT id, board_id, name, goal, status, start_date, end_date, created_at
         FROM sprints WHERE board_id = ? ORDER BY created_at ASC",
    )
    .bind(&board_row.id)
    .fetch_all(pool)
    .await?;

    let mut columns = Vec::with_capacity(col_rows.len());
    for col in col_rows {
        let card_rows: Vec<CardRow> = sqlx::query_as(
            "SELECT id, column_id, sprint_id, item_key, item_type, title, description, priority, story_points, labels_json, position, created_at, updated_at
             FROM cards WHERE column_id = ? ORDER BY position ASC",
        )
        .bind(&col.id)
        .fetch_all(pool)
        .await?;

        let mut cards = Vec::with_capacity(card_rows.len());
        for c in card_rows {
            cards.push(load_card_with_subtasks(pool, c).await?);
        }

        columns.push(BoardColumn {
            id: col.id,
            board_id: col.board_id,
            title: col.title,
            position: col.position,
            cards,
        });
    }

    let members = load_board_members_list(pool, &board_row).await?;

    Ok(Board {
        id: board_row.id,
        owner_id: board_row.owner_id,
        title: board_row.title,
        description: board_row.description,
        icon: board_row.icon,
        theme_hex: board_row.theme_hex,
        share_token: board_row.share_token,
        role,
        created_at: board_row.created_at,
        columns,
        sprints: sprint_rows.into_iter().map(Sprint::from).collect(),
        members,
    })
}

pub async fn list_boards(
    State(pool): State<SqlitePool>,
    Extension(user): Extension<User>,
) -> Result<Json<Vec<Board>>, AppError> {
    let board_rows: Vec<(String,)> = sqlx::query_as(
        "SELECT DISTINCT b.id
         FROM boards b
         LEFT JOIN board_members bm ON bm.board_id = b.id
         WHERE b.owner_id = ? OR bm.user_id = ?
         ORDER BY b.created_at ASC",
    )
    .bind(&user.id)
    .bind(&user.id)
    .fetch_all(&pool)
    .await?;

    let mut boards = Vec::with_capacity(board_rows.len());
    for (id,) in board_rows {
        boards.push(load_board_by_id(&pool, &id, Some(&user.id)).await?);
    }

    Ok(Json(boards))
}

pub async fn get_board(
    State(pool): State<SqlitePool>,
    Extension(user): Extension<User>,
    Path(id): Path<String>,
) -> Result<Json<Board>, AppError> {
    let board = load_board_by_id(&pool, &id, Some(&user.id)).await?;
    Ok(Json(board))
}

pub async fn create_board(
    State(pool): State<SqlitePool>,
    Extension(user): Extension<User>,
    Json(payload): Json<CreateBoardRequest>,
) -> Result<(StatusCode, Json<Board>), AppError> {
    let title = payload.title.trim();
    if title.is_empty() {
        return Err(AppError::BadRequest("Board title cannot be empty".to_string()));
    }

    let board_id = Uuid::new_v4().to_string();
    let now = Utc::now().to_rfc3339();

    let mut tx = pool.begin().await?;
    sqlx::query(
        "INSERT INTO boards (id, owner_id, title, description, icon, theme_hex, created_at) VALUES (?, ?, ?, ?, ?, ?, ?)",
    )
    .bind(&board_id)
    .bind(&user.id)
    .bind(title)
    .bind(payload.description.trim())
    .bind(if payload.icon.trim().is_empty() { "📋" } else { payload.icon.trim() })
    .bind(if payload.theme_hex.trim().is_empty() { "#7C6AE6" } else { payload.theme_hex.trim() })
    .bind(&now)
    .execute(&mut *tx)
    .await?;

    for (pos, col_title) in ["To Do", "In Progress", "In Review", "Done"]
        .into_iter()
        .enumerate()
    {
        sqlx::query("INSERT INTO columns (id, board_id, title, position) VALUES (?, ?, ?, ?)")
            .bind(Uuid::new_v4().to_string())
            .bind(&board_id)
            .bind(col_title)
            .bind(pos as i64)
            .execute(&mut *tx)
            .await?;
    }
    tx.commit().await?;

    let board = load_board_by_id(&pool, &board_id, Some(&user.id)).await?;
    Ok((StatusCode::CREATED, Json(board)))
}

pub async fn update_board(
    State(pool): State<SqlitePool>,
    Extension(user): Extension<User>,
    Path(id): Path<String>,
    Json(payload): Json<UpdateBoardRequest>,
) -> Result<Json<Board>, AppError> {
    let title = payload.title.trim();
    if title.is_empty() {
        return Err(AppError::BadRequest("Board title cannot be empty".to_string()));
    }

    let res = sqlx::query("UPDATE boards SET title = ?, description = ? WHERE id = ?")
        .bind(title)
        .bind(payload.description.trim())
        .bind(&id)
        .execute(&pool)
        .await?;

    if res.rows_affected() == 0 {
        return Err(AppError::NotFound(format!("Board {id} not found")));
    }

    let board = load_board_by_id(&pool, &id, Some(&user.id)).await?;
    Ok(Json(board))
}

pub async fn delete_board(
    State(pool): State<SqlitePool>,
    Path(id): Path<String>,
) -> Result<StatusCode, AppError> {
    let res = sqlx::query("DELETE FROM boards WHERE id = ?")
        .bind(&id)
        .execute(&pool)
        .await?;

    if res.rows_affected() == 0 {
        return Err(AppError::NotFound(format!("Board {id} not found")));
    }

    Ok(StatusCode::NO_CONTENT)
}

pub async fn create_column(
    State(pool): State<SqlitePool>,
    Path(board_id): Path<String>,
    Json(payload): Json<CreateColumnRequest>,
) -> Result<(StatusCode, Json<BoardColumn>), AppError> {
    let title = payload.title.trim();
    if title.is_empty() {
        return Err(AppError::BadRequest("Column title cannot be empty".to_string()));
    }

    let exists: Option<(String,)> = sqlx::query_as("SELECT id FROM boards WHERE id = ?")
        .bind(&board_id)
        .fetch_optional(&pool)
        .await?;
    if exists.is_none() {
        return Err(AppError::NotFound(format!("Board {board_id} not found")));
    }

    let position = match payload.position {
        Some(pos) => pos,
        None => {
            let (count,): (i64,) =
                sqlx::query_as("SELECT COUNT(*) FROM columns WHERE board_id = ?")
                    .bind(&board_id)
                    .fetch_one(&pool)
                    .await?;
            count
        }
    };

    let col_id = Uuid::new_v4().to_string();
    sqlx::query("INSERT INTO columns (id, board_id, title, position) VALUES (?, ?, ?, ?)")
        .bind(&col_id)
        .bind(&board_id)
        .bind(title)
        .bind(position)
        .execute(&pool)
        .await?;

    Ok((
        StatusCode::CREATED,
        Json(BoardColumn {
            id: col_id,
            board_id,
            title: title.to_string(),
            position,
            cards: vec![],
        }),
    ))
}

pub async fn update_column(
    State(pool): State<SqlitePool>,
    Path(id): Path<String>,
    Json(payload): Json<UpdateColumnRequest>,
) -> Result<Json<BoardColumn>, AppError> {
    let title = payload.title.trim();
    if title.is_empty() {
        return Err(AppError::BadRequest("Column title cannot be empty".to_string()));
    }

    let res = sqlx::query("UPDATE columns SET title = ?, position = ? WHERE id = ?")
        .bind(title)
        .bind(payload.position)
        .bind(&id)
        .execute(&pool)
        .await?;

    if res.rows_affected() == 0 {
        return Err(AppError::NotFound(format!("Column {id} not found")));
    }

    let col: ColumnRow =
        sqlx::query_as("SELECT id, board_id, title, position FROM columns WHERE id = ?")
            .bind(&id)
            .fetch_one(&pool)
            .await?;

    let card_rows: Vec<CardRow> = sqlx::query_as(
        "SELECT id, column_id, sprint_id, item_key, item_type, title, description, priority, story_points, labels_json, position, created_at, updated_at
         FROM cards WHERE column_id = ? ORDER BY position ASC",
    )
    .bind(&col.id)
    .fetch_all(&pool)
    .await?;

    let mut cards = Vec::with_capacity(card_rows.len());
    for c in card_rows {
        cards.push(load_card_with_subtasks(&pool, c).await?);
    }

    Ok(Json(BoardColumn {
        id: col.id,
        board_id: col.board_id,
        title: col.title,
        position: col.position,
        cards,
    }))
}

pub async fn delete_column(
    State(pool): State<SqlitePool>,
    Path(id): Path<String>,
) -> Result<StatusCode, AppError> {
    let res = sqlx::query("DELETE FROM columns WHERE id = ?")
        .bind(&id)
        .execute(&pool)
        .await?;

    if res.rows_affected() == 0 {
        return Err(AppError::NotFound(format!("Column {id} not found")));
    }

    Ok(StatusCode::NO_CONTENT)
}

pub async fn create_card(
    State(pool): State<SqlitePool>,
    Path(column_id): Path<String>,
    Json(payload): Json<CreateCardRequest>,
) -> Result<(StatusCode, Json<CardItem>), AppError> {
    let title = payload.title.trim();
    if title.is_empty() {
        return Err(AppError::BadRequest("Card title cannot be empty".to_string()));
    }

    let exists: Option<(String,)> = sqlx::query_as("SELECT id FROM columns WHERE id = ?")
        .bind(&column_id)
        .fetch_optional(&pool)
        .await?;
    if exists.is_none() {
        return Err(AppError::NotFound(format!("Column {column_id} not found")));
    }

    let position = match payload.position {
        Some(pos) => pos,
        None => {
            let (count,): (i64,) =
                sqlx::query_as("SELECT COUNT(*) FROM cards WHERE column_id = ?")
                    .bind(&column_id)
                    .fetch_one(&pool)
                    .await?;
            count
        }
    };

    let (total_cards,): (i64,) = sqlx::query_as("SELECT COUNT(*) FROM cards")
        .fetch_one(&pool)
        .await?;
    let item_key = format!("FLOW-{}", total_cards + 1);

    let card_id = Uuid::new_v4().to_string();
    let now = Utc::now().to_rfc3339();
    let labels_json = serde_json::to_string(&payload.labels).unwrap_or_else(|_| "[]".to_string());

    sqlx::query(
        "INSERT INTO cards (id, column_id, sprint_id, item_key, item_type, title, description, priority, story_points, labels_json, position, created_at, updated_at)
         VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)",
    )
    .bind(&card_id)
    .bind(&column_id)
    .bind(&payload.sprint_id)
    .bind(&item_key)
    .bind(payload.item_type.to_lowercase())
    .bind(title)
    .bind(payload.description.trim())
    .bind(payload.priority.to_lowercase())
    .bind(payload.story_points)
    .bind(&labels_json)
    .bind(position)
    .bind(&now)
    .bind(&now)
    .execute(&pool)
    .await?;

    for uid in &payload.assignee_ids {
        let _ = sqlx::query("INSERT OR IGNORE INTO card_assignees (card_id, user_id) VALUES (?, ?)")
            .bind(&card_id)
            .bind(uid)
            .execute(&pool)
            .await;
    }

    let row: CardRow = sqlx::query_as(
        "SELECT id, column_id, sprint_id, item_key, item_type, title, description, priority, story_points, labels_json, position, created_at, updated_at
         FROM cards WHERE id = ?",
    )
    .bind(&card_id)
    .fetch_one(&pool)
    .await?;

    Ok((
        StatusCode::CREATED,
        Json(load_card_with_subtasks(&pool, row).await?),
    ))
}

pub async fn update_card(
    State(pool): State<SqlitePool>,
    Path(id): Path<String>,
    Json(payload): Json<UpdateCardRequest>,
) -> Result<Json<CardItem>, AppError> {
    let title = payload.title.trim();
    if title.is_empty() {
        return Err(AppError::BadRequest("Card title cannot be empty".to_string()));
    }

    let existing: CardRow = sqlx::query_as(
        "SELECT id, column_id, sprint_id, item_key, item_type, title, description, priority, story_points, labels_json, position, created_at, updated_at
         FROM cards WHERE id = ?",
    )
    .bind(&id)
    .fetch_optional(&pool)
    .await?
    .ok_or_else(|| AppError::NotFound(format!("Card {id} not found")))?;

    let target_col_exists: Option<(String,)> =
        sqlx::query_as("SELECT id FROM columns WHERE id = ?")
            .bind(&payload.column_id)
            .fetch_optional(&pool)
            .await?;
    if target_col_exists.is_none() {
        return Err(AppError::NotFound(format!(
            "Target column {} not found",
            payload.column_id
        )));
    }

    let now = Utc::now().to_rfc3339();
    let labels_json = serde_json::to_string(&payload.labels).unwrap_or_else(|_| "[]".to_string());

    let mut tx = pool.begin().await?;

    let mut target_ids: Vec<(String,)> = sqlx::query_as(
        "SELECT id FROM cards WHERE column_id = ? AND id != ? ORDER BY position ASC",
    )
    .bind(&payload.column_id)
    .bind(&id)
    .fetch_all(&mut *tx)
    .await?;

    let insert_idx = (payload.position.max(0) as usize).min(target_ids.len());
    target_ids.insert(insert_idx, (id.clone(),));

    sqlx::query(
        "UPDATE cards
         SET column_id = ?, sprint_id = ?, item_type = ?, title = ?, description = ?, priority = ?, story_points = ?, labels_json = ?, position = ?, updated_at = ?
         WHERE id = ?",
    )
    .bind(&payload.column_id)
    .bind(&payload.sprint_id)
    .bind(payload.item_type.to_lowercase())
    .bind(title)
    .bind(payload.description.trim())
    .bind(payload.priority.to_lowercase())
    .bind(payload.story_points)
    .bind(&labels_json)
    .bind(insert_idx as i64)
    .bind(&now)
    .bind(&id)
    .execute(&mut *tx)
    .await?;

    for (pos, (card_id,)) in target_ids.iter().enumerate() {
        sqlx::query("UPDATE cards SET position = ? WHERE id = ?")
            .bind(pos as i64)
            .bind(card_id)
            .execute(&mut *tx)
            .await?;
    }

    if existing.column_id != payload.column_id {
        let old_ids: Vec<(String,)> =
            sqlx::query_as("SELECT id FROM cards WHERE column_id = ? ORDER BY position ASC")
                .bind(&existing.column_id)
                .fetch_all(&mut *tx)
                .await?;
        for (pos, (card_id,)) in old_ids.iter().enumerate() {
            sqlx::query("UPDATE cards SET position = ? WHERE id = ?")
                .bind(pos as i64)
                .bind(card_id)
                .execute(&mut *tx)
                .await?;
        }
    }

    sqlx::query("DELETE FROM card_assignees WHERE card_id = ?")
        .bind(&id)
        .execute(&mut *tx)
        .await?;
    for uid in &payload.assignee_ids {
        let _ = sqlx::query("INSERT OR IGNORE INTO card_assignees (card_id, user_id) VALUES (?, ?)")
            .bind(&id)
            .bind(uid)
            .execute(&mut *tx)
            .await;
    }

    tx.commit().await?;

    let updated: CardRow = sqlx::query_as(
        "SELECT id, column_id, sprint_id, item_key, item_type, title, description, priority, story_points, labels_json, position, created_at, updated_at
         FROM cards WHERE id = ?",
    )
    .bind(&id)
    .fetch_one(&pool)
    .await?;

    Ok(Json(load_card_with_subtasks(&pool, updated).await?))
}

pub async fn delete_card(
    State(pool): State<SqlitePool>,
    Path(id): Path<String>,
) -> Result<StatusCode, AppError> {
    let res = sqlx::query("DELETE FROM cards WHERE id = ?")
        .bind(&id)
        .execute(&pool)
        .await?;

    if res.rows_affected() == 0 {
        return Err(AppError::NotFound(format!("Card {id} not found")));
    }

    Ok(StatusCode::NO_CONTENT)
}

// --- Sprints ---

pub async fn list_sprints(
    State(pool): State<SqlitePool>,
    Path(board_id): Path<String>,
) -> Result<Json<Vec<Sprint>>, AppError> {
    let rows: Vec<SprintRow> = sqlx::query_as(
        "SELECT id, board_id, name, goal, status, start_date, end_date, created_at
         FROM sprints WHERE board_id = ? ORDER BY created_at ASC",
    )
    .bind(&board_id)
    .fetch_all(&pool)
    .await?;

    Ok(Json(rows.into_iter().map(Sprint::from).collect()))
}

pub async fn create_sprint(
    State(pool): State<SqlitePool>,
    Path(board_id): Path<String>,
    Json(payload): Json<CreateSprintRequest>,
) -> Result<(StatusCode, Json<Sprint>), AppError> {
    let name = payload.name.trim();
    if name.is_empty() {
        return Err(AppError::BadRequest("Sprint name cannot be empty".to_string()));
    }

    let sprint_id = Uuid::new_v4().to_string();
    let now = Utc::now().to_rfc3339();

    sqlx::query(
        "INSERT INTO sprints (id, board_id, name, goal, status, start_date, end_date, created_at)
         VALUES (?, ?, ?, ?, ?, ?, ?, ?)",
    )
    .bind(&sprint_id)
    .bind(&board_id)
    .bind(name)
    .bind(payload.goal.trim())
    .bind(payload.status.to_lowercase())
    .bind(&payload.start_date)
    .bind(&payload.end_date)
    .bind(&now)
    .execute(&pool)
    .await?;

    let row: SprintRow = sqlx::query_as(
        "SELECT id, board_id, name, goal, status, start_date, end_date, created_at FROM sprints WHERE id = ?",
    )
    .bind(&sprint_id)
    .fetch_one(&pool)
    .await?;

    Ok((StatusCode::CREATED, Json(Sprint::from(row))))
}

pub async fn update_sprint(
    State(pool): State<SqlitePool>,
    Path(id): Path<String>,
    Json(payload): Json<UpdateSprintRequest>,
) -> Result<Json<Sprint>, AppError> {
    let name = payload.name.trim();
    if name.is_empty() {
        return Err(AppError::BadRequest("Sprint name cannot be empty".to_string()));
    }

    let res = sqlx::query(
        "UPDATE sprints SET name = ?, goal = ?, status = ?, start_date = ?, end_date = ? WHERE id = ?",
    )
    .bind(name)
    .bind(payload.goal.trim())
    .bind(payload.status.to_lowercase())
    .bind(&payload.start_date)
    .bind(&payload.end_date)
    .bind(&id)
    .execute(&pool)
    .await?;

    if res.rows_affected() == 0 {
        return Err(AppError::NotFound(format!("Sprint {id} not found")));
    }

    let row: SprintRow = sqlx::query_as(
        "SELECT id, board_id, name, goal, status, start_date, end_date, created_at FROM sprints WHERE id = ?",
    )
    .bind(&id)
    .fetch_one(&pool)
    .await?;

    Ok(Json(Sprint::from(row)))
}

pub async fn delete_sprint(
    State(pool): State<SqlitePool>,
    Path(id): Path<String>,
) -> Result<StatusCode, AppError> {
    let res = sqlx::query("DELETE FROM sprints WHERE id = ?")
        .bind(&id)
        .execute(&pool)
        .await?;

    if res.rows_affected() == 0 {
        return Err(AppError::NotFound(format!("Sprint {id} not found")));
    }

    Ok(StatusCode::NO_CONTENT)
}

// --- Subtasks ---

pub async fn create_subtask(
    State(pool): State<SqlitePool>,
    Path(card_id): Path<String>,
    Json(payload): Json<CreateSubtaskRequest>,
) -> Result<(StatusCode, Json<Subtask>), AppError> {
    let title = payload.title.trim();
    if title.is_empty() {
        return Err(AppError::BadRequest("Subtask title cannot be empty".to_string()));
    }

    let (count,): (i64,) = sqlx::query_as("SELECT COUNT(*) FROM subtasks WHERE card_id = ?")
        .bind(&card_id)
        .fetch_one(&pool)
        .await?;

    let id = Uuid::new_v4().to_string();
    sqlx::query(
        "INSERT INTO subtasks (id, card_id, title, completed, position) VALUES (?, ?, ?, 0, ?)",
    )
    .bind(&id)
    .bind(&card_id)
    .bind(title)
    .bind(count)
    .execute(&pool)
    .await?;

    for uid in &payload.assignee_ids {
        let _ = sqlx::query(
            "INSERT OR IGNORE INTO subtask_assignees (subtask_id, user_id) VALUES (?, ?)",
        )
        .bind(&id)
        .bind(uid)
        .execute(&pool)
        .await;
    }

    let assignees = load_subtask_assignees(&pool, &id).await?;

    Ok((
        StatusCode::CREATED,
        Json(Subtask {
            id,
            card_id,
            title: title.to_string(),
            completed: false,
            position: count,
            assignees,
        }),
    ))
}

pub async fn update_subtask(
    State(pool): State<SqlitePool>,
    Path(id): Path<String>,
    Json(payload): Json<UpdateSubtaskRequest>,
) -> Result<Json<Subtask>, AppError> {
    let res = sqlx::query("UPDATE subtasks SET title = ?, completed = ? WHERE id = ?")
        .bind(payload.title.trim())
        .bind(if payload.completed { 1_i64 } else { 0_i64 })
        .bind(&id)
        .execute(&pool)
        .await?;

    if res.rows_affected() == 0 {
        return Err(AppError::NotFound(format!("Subtask {id} not found")));
    }

    sqlx::query("DELETE FROM subtask_assignees WHERE subtask_id = ?")
        .bind(&id)
        .execute(&pool)
        .await?;
    for uid in &payload.assignee_ids {
        let _ = sqlx::query(
            "INSERT OR IGNORE INTO subtask_assignees (subtask_id, user_id) VALUES (?, ?)",
        )
        .bind(&id)
        .bind(uid)
        .execute(&pool)
        .await;
    }

    let row: SubtaskRow = sqlx::query_as(
        "SELECT id, card_id, title, completed, position FROM subtasks WHERE id = ?",
    )
    .bind(&id)
    .fetch_one(&pool)
    .await?;

    let assignees = load_subtask_assignees(&pool, &id).await?;

    Ok(Json(Subtask {
        id: row.id,
        card_id: row.card_id,
        title: row.title,
        completed: row.completed != 0,
        position: row.position,
        assignees,
    }))
}

pub async fn delete_subtask(
    State(pool): State<SqlitePool>,
    Path(id): Path<String>,
) -> Result<StatusCode, AppError> {
    let res = sqlx::query("DELETE FROM subtasks WHERE id = ?")
        .bind(&id)
        .execute(&pool)
        .await?;

    if res.rows_affected() == 0 {
        return Err(AppError::NotFound(format!("Subtask {id} not found")));
    }

    Ok(StatusCode::NO_CONTENT)
}

// --- Sharing & Public Read-Only Links ---

pub async fn enable_share_link(
    State(pool): State<SqlitePool>,
    Path(board_id): Path<String>,
) -> Result<Json<ShareLinkResponse>, AppError> {
    let existing: Option<(Option<String>,)> =
        sqlx::query_as("SELECT share_token FROM boards WHERE id = ?")
            .bind(&board_id)
            .fetch_optional(&pool)
            .await?;

    let current = existing
        .ok_or_else(|| AppError::NotFound(format!("Board {board_id} not found")))?
        .0;

    let token = match current {
        Some(t) if !t.is_empty() => t,
        _ => {
            let t = Uuid::new_v4().to_string();
            sqlx::query("UPDATE boards SET share_token = ? WHERE id = ?")
                .bind(&t)
                .bind(&board_id)
                .execute(&pool)
                .await?;
            t
        }
    };

    Ok(Json(ShareLinkResponse { share_token: token }))
}

pub async fn revoke_share_link(
    State(pool): State<SqlitePool>,
    Path(board_id): Path<String>,
) -> Result<StatusCode, AppError> {
    let res = sqlx::query("UPDATE boards SET share_token = NULL WHERE id = ?")
        .bind(&board_id)
        .execute(&pool)
        .await?;

    if res.rows_affected() == 0 {
        return Err(AppError::NotFound(format!("Board {board_id} not found")));
    }
    Ok(StatusCode::NO_CONTENT)
}

pub async fn get_public_board(
    State(pool): State<SqlitePool>,
    Path(share_token): Path<String>,
) -> Result<Json<Board>, AppError> {
    let row: Option<(String,)> =
        sqlx::query_as("SELECT id FROM boards WHERE share_token = ?")
            .bind(&share_token)
            .fetch_optional(&pool)
            .await?;

    let (board_id,) = row
        .ok_or_else(|| AppError::NotFound("Public board link not found or revoked".to_string()))?;

    let board = load_board_by_id(&pool, &board_id, None).await?;
    Ok(Json(board))
}

pub async fn list_board_members(
    State(pool): State<SqlitePool>,
    Path(board_id): Path<String>,
) -> Result<Json<Vec<BoardMember>>, AppError> {
    let board_row: BoardRow = sqlx::query_as(
        "SELECT id, owner_id, title, description, icon, theme_hex, share_token, created_at FROM boards WHERE id = ?",
    )
    .bind(&board_id)
    .fetch_optional(&pool)
    .await?
    .ok_or_else(|| AppError::NotFound(format!("Board {board_id} not found")))?;

    let members = load_board_members_list(&pool, &board_row).await?;
    Ok(Json(members))
}

pub async fn add_board_member(
    State(pool): State<SqlitePool>,
    Path(board_id): Path<String>,
    Json(payload): Json<AddBoardMemberRequest>,
) -> Result<(StatusCode, Json<BoardMember>), AppError> {
    let email = payload.email.trim().to_lowercase();
    let user: Option<(String, String, String, String)> =
        sqlx::query_as("SELECT id, name, email, avatar_url FROM users WHERE email = ?")
            .bind(&email)
            .fetch_optional(&pool)
            .await?;

    let (user_id, name, user_email, avatar_url) = user.ok_or_else(|| {
        AppError::NotFound(format!("No registered user found with email {email}"))
    })?;

    let now = Utc::now().to_rfc3339();
    let role = payload.role.to_lowercase();
    sqlx::query(
        "INSERT INTO board_members (board_id, user_id, role, created_at)
         VALUES (?, ?, ?, ?)
         ON CONFLICT(board_id, user_id) DO UPDATE SET role = excluded.role",
    )
    .bind(&board_id)
    .bind(&user_id)
    .bind(&role)
    .bind(&now)
    .execute(&pool)
    .await?;

    Ok((
        StatusCode::CREATED,
        Json(BoardMember {
            user_id,
            name,
            email: user_email,
            avatar_url,
            role,
        }),
    ))
}

pub async fn update_board_member_role(
    State(pool): State<SqlitePool>,
    Path((board_id, user_id)): Path<(String, String)>,
    Json(payload): Json<UpdateBoardMemberRoleRequest>,
) -> Result<StatusCode, AppError> {
    let role = payload.role.to_lowercase();
    let res = sqlx::query("UPDATE board_members SET role = ? WHERE board_id = ? AND user_id = ?")
        .bind(&role)
        .bind(&board_id)
        .bind(&user_id)
        .execute(&pool)
        .await?;

    if res.rows_affected() == 0 {
        return Err(AppError::NotFound("Board member not found".to_string()));
    }
    Ok(StatusCode::NO_CONTENT)
}

pub async fn remove_board_member(
    State(pool): State<SqlitePool>,
    Path((board_id, user_id)): Path<(String, String)>,
) -> Result<StatusCode, AppError> {
    sqlx::query("DELETE FROM board_members WHERE board_id = ? AND user_id = ?")
        .bind(&board_id)
        .bind(&user_id)
        .execute(&pool)
        .await?;
    Ok(StatusCode::NO_CONTENT)
}
