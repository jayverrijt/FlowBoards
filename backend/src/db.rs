use chrono::Utc;
use sqlx::{sqlite::SqlitePoolOptions, SqlitePool};
use uuid::Uuid;

pub async fn init_db(database_url: &str) -> Result<SqlitePool, sqlx::Error> {
    let pool = SqlitePoolOptions::new()
        .max_connections(5)
        .connect(database_url)
        .await?;

    sqlx::query("PRAGMA foreign_keys = ON;")
        .execute(&pool)
        .await?;

    sqlx::query(
        r#"
        CREATE TABLE IF NOT EXISTS users (
            id TEXT PRIMARY KEY,
            name TEXT NOT NULL,
            email TEXT NOT NULL UNIQUE,
            password_hash TEXT NOT NULL,
            created_at TEXT NOT NULL
        );
        "#,
    )
    .execute(&pool)
    .await?;

    sqlx::query(
        r#"
        CREATE TABLE IF NOT EXISTS sessions (
            token TEXT PRIMARY KEY,
            user_id TEXT NOT NULL,
            created_at TEXT NOT NULL,
            FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
        );
        "#,
    )
    .execute(&pool)
    .await?;

    sqlx::query(
        r#"
        CREATE TABLE IF NOT EXISTS boards (
            id TEXT PRIMARY KEY,
            title TEXT NOT NULL,
            description TEXT NOT NULL DEFAULT '',
            icon TEXT NOT NULL DEFAULT '⚡',
            theme_hex TEXT NOT NULL DEFAULT '#7C6AE6',
            share_token TEXT,
            created_at TEXT NOT NULL
        );
        "#,
    )
    .execute(&pool)
    .await?;

    sqlx::query(
        r#"
        CREATE TABLE IF NOT EXISTS columns (
            id TEXT PRIMARY KEY,
            board_id TEXT NOT NULL,
            title TEXT NOT NULL,
            position INTEGER NOT NULL DEFAULT 0,
            FOREIGN KEY (board_id) REFERENCES boards(id) ON DELETE CASCADE
        );
        "#,
    )
    .execute(&pool)
    .await?;

    sqlx::query(
        r#"
        CREATE TABLE IF NOT EXISTS sprints (
            id TEXT PRIMARY KEY,
            board_id TEXT NOT NULL,
            name TEXT NOT NULL,
            goal TEXT NOT NULL DEFAULT '',
            status TEXT NOT NULL DEFAULT 'planned',
            start_date TEXT,
            end_date TEXT,
            created_at TEXT NOT NULL,
            FOREIGN KEY (board_id) REFERENCES boards(id) ON DELETE CASCADE
        );
        "#,
    )
    .execute(&pool)
    .await?;

    sqlx::query(
        r#"
        CREATE TABLE IF NOT EXISTS cards (
            id TEXT PRIMARY KEY,
            column_id TEXT NOT NULL,
            sprint_id TEXT,
            item_key TEXT NOT NULL DEFAULT '',
            item_type TEXT NOT NULL DEFAULT 'story',
            title TEXT NOT NULL,
            description TEXT NOT NULL DEFAULT '',
            priority TEXT NOT NULL DEFAULT 'medium',
            story_points INTEGER,
            labels_json TEXT NOT NULL DEFAULT '[]',
            position INTEGER NOT NULL DEFAULT 0,
            created_at TEXT NOT NULL,
            updated_at TEXT NOT NULL,
            FOREIGN KEY (column_id) REFERENCES columns(id) ON DELETE CASCADE,
            FOREIGN KEY (sprint_id) REFERENCES sprints(id) ON DELETE SET NULL
        );
        "#,
    )
    .execute(&pool)
    .await?;

    sqlx::query(
        r#"
        CREATE TABLE IF NOT EXISTS subtasks (
            id TEXT PRIMARY KEY,
            card_id TEXT NOT NULL,
            title TEXT NOT NULL,
            completed INTEGER NOT NULL DEFAULT 0,
            position INTEGER NOT NULL DEFAULT 0,
            FOREIGN KEY (card_id) REFERENCES cards(id) ON DELETE CASCADE
        );
        "#,
    )
    .execute(&pool)
    .await?;

    sqlx::query(
        r#"
        CREATE TABLE IF NOT EXISTS board_members (
            board_id TEXT NOT NULL,
            user_id TEXT NOT NULL,
            role TEXT NOT NULL DEFAULT 'editor',
            created_at TEXT NOT NULL,
            PRIMARY KEY (board_id, user_id),
            FOREIGN KEY (board_id) REFERENCES boards(id) ON DELETE CASCADE,
            FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
        );
        "#,
    )
    .execute(&pool)
    .await?;

    // Safe additive migrations for existing SQLite databases
    for sql in [
        "ALTER TABLE boards ADD COLUMN icon TEXT NOT NULL DEFAULT '⚡';",
        "ALTER TABLE boards ADD COLUMN theme_hex TEXT NOT NULL DEFAULT '#7C6AE6';",
        "ALTER TABLE boards ADD COLUMN share_token TEXT;",
        "ALTER TABLE cards ADD COLUMN sprint_id TEXT;",
        "ALTER TABLE cards ADD COLUMN item_key TEXT NOT NULL DEFAULT '';",
        "ALTER TABLE cards ADD COLUMN item_type TEXT NOT NULL DEFAULT 'story';",
        "ALTER TABLE cards ADD COLUMN story_points INTEGER;",
    ] {
        let _ = sqlx::query(sql).execute(&pool).await;
    }

    seed_if_empty(&pool).await?;
    Ok(pool)
}

async fn seed_if_empty(pool: &SqlitePool) -> Result<(), sqlx::Error> {
    let (count,): (i64,) = sqlx::query_as("SELECT COUNT(*) FROM boards")
        .fetch_one(pool)
        .await?;

    if count > 0 {
        return Ok(());
    }

    let now = Utc::now().to_rfc3339();
    let board_id = Uuid::new_v4().to_string();

    sqlx::query(
        "INSERT INTO boards (id, title, description, icon, theme_hex, created_at) VALUES (?, ?, ?, ?, ?, ?)",
    )
    .bind(&board_id)
    .bind("Workspace")
    .bind("Powered by Rust + Axum + SQLite")
    .bind("⚡")
    .bind("#7C6AE6")
    .bind(&now)
    .execute(pool)
    .await?;

    let sprint_id = Uuid::new_v4().to_string();
    sqlx::query(
        "INSERT INTO sprints (id, board_id, name, goal, status, created_at) VALUES (?, ?, ?, ?, ?, ?)",
    )
    .bind(&sprint_id)
    .bind(&board_id)
    .bind("Sprint 1")
    .bind("Ship FlowBoards MVP with Sprints, Story Points & Subtasks")
    .bind("active")
    .bind(&now)
    .execute(pool)
    .await?;

    let columns = [
        ("To Do", 0_i64),
        ("In Progress", 1_i64),
        ("In Review", 2_i64),
        ("Done", 3_i64),
    ];

    let mut col_ids = Vec::new();
    for (title, pos) in columns {
        let col_id = Uuid::new_v4().to_string();
        sqlx::query("INSERT INTO columns (id, board_id, title, position) VALUES (?, ?, ?, ?)")
            .bind(&col_id)
            .bind(&board_id)
            .bind(title)
            .bind(pos)
            .execute(pool)
            .await?;
        col_ids.push(col_id);
    }

    let card1_id = Uuid::new_v4().to_string();
    sqlx::query(
        "INSERT INTO cards (id, column_id, sprint_id, item_key, item_type, title, description, priority, story_points, labels_json, position, created_at, updated_at)
         VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)",
    )
    .bind(&card1_id)
    .bind(&col_ids[0])
    .bind(&sprint_id)
    .bind("FLOW-1")
    .bind("story")
    .bind("User authentication & workspace sync")
    .bind("As a user, I want my boards and sprints synced via Rust REST API.")
    .bind("high")
    .bind(5_i64)
    .bind(r#"["rust","api"]"#)
    .bind(0_i64)
    .bind(&now)
    .bind(&now)
    .execute(pool)
    .await?;

    sqlx::query("INSERT INTO subtasks (id, card_id, title, completed, position) VALUES (?, ?, ?, ?, ?)")
        .bind(Uuid::new_v4().to_string())
        .bind(&card1_id)
        .bind("Create SQLite schema")
        .bind(1_i64)
        .bind(0_i64)
        .execute(pool)
        .await?;

    sqlx::query("INSERT INTO subtasks (id, card_id, title, completed, position) VALUES (?, ?, ?, ?, ?)")
        .bind(Uuid::new_v4().to_string())
        .bind(&card1_id)
        .bind("Add Axum CRUD routes")
        .bind(0_i64)
        .bind(1_i64)
        .execute(pool)
        .await?;

    let card2_id = Uuid::new_v4().to_string();
    sqlx::query(
        "INSERT INTO cards (id, column_id, sprint_id, item_key, item_type, title, description, priority, story_points, labels_json, position, created_at, updated_at)
         VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)",
    )
    .bind(&card2_id)
    .bind(&col_ids[1])
    .bind(&sprint_id)
    .bind("FLOW-2")
    .bind("bug")
    .bind("Fix Esc dialog dispose animation")
    .bind("Ensure TextEditingController is owned by State.")
    .bind("urgent")
    .bind(2_i64)
    .bind(r#"["flutter","bugfix"]"#)
    .bind(0_i64)
    .bind(&now)
    .bind(&now)
    .execute(pool)
    .await?;

    Ok(())
}
