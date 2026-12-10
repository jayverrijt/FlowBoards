use serde::{Deserialize, Serialize};

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct User {
    pub id: String,
    pub name: String,
    pub email: String,
    pub avatar_url: String,
    pub created_at: String,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct AuthResponse {
    pub token: String,
    pub user: User,
}

#[derive(Debug, Deserialize)]
pub struct RegisterRequest {
    pub name: String,
    pub email: String,
    pub password: String,
    #[serde(default)]
    pub avatar_url: String,
}

#[derive(Debug, Deserialize)]
pub struct LoginRequest {
    pub email: String,
    pub password: String,
}

#[derive(Debug, Deserialize)]
pub struct UpdateProfileRequest {
    pub name: String,
    #[serde(default)]
    pub avatar_url: String,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct Subtask {
    pub id: String,
    pub card_id: String,
    pub title: String,
    pub completed: bool,
    pub position: i64,
    pub assignees: Vec<User>,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct Sprint {
    pub id: String,
    pub board_id: String,
    pub name: String,
    pub goal: String,
    pub status: String,
    pub start_date: Option<String>,
    pub end_date: Option<String>,
    pub created_at: String,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct CardItem {
    pub id: String,
    pub column_id: String,
    pub sprint_id: Option<String>,
    pub item_key: String,
    pub item_type: String,
    pub title: String,
    pub description: String,
    pub priority: String,
    pub story_points: Option<i64>,
    pub labels: Vec<String>,
    pub subtasks: Vec<Subtask>,
    pub assignees: Vec<User>,
    pub position: i64,
    pub created_at: String,
    pub updated_at: String,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct BoardColumn {
    pub id: String,
    pub board_id: String,
    pub title: String,
    pub position: i64,
    pub cards: Vec<CardItem>,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct Board {
    pub id: String,
    pub owner_id: String,
    pub title: String,
    pub description: String,
    pub icon: String,
    pub theme_hex: String,
    pub share_token: Option<String>,
    pub role: String, // owner | admin | editor | viewer
    pub created_at: String,
    pub columns: Vec<BoardColumn>,
    pub sprints: Vec<Sprint>,
    pub members: Vec<BoardMember>,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct BoardMember {
    pub user_id: String,
    pub name: String,
    pub email: String,
    pub avatar_url: String,
    pub role: String,
}

#[derive(Debug, Deserialize)]
pub struct AddBoardMemberRequest {
    pub email: String,
    #[serde(default = "default_member_role")]
    pub role: String,
}

#[derive(Debug, Deserialize)]
pub struct UpdateBoardMemberRoleRequest {
    pub role: String,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct ShareLinkResponse {
    pub share_token: String,
}

#[derive(Debug, Deserialize)]
pub struct CreateBoardRequest {
    pub title: String,
    #[serde(default)]
    pub description: String,
    #[serde(default = "default_icon")]
    pub icon: String,
    #[serde(default = "default_theme_hex")]
    pub theme_hex: String,
}

#[derive(Debug, Deserialize)]
pub struct UpdateBoardRequest {
    pub title: String,
    #[serde(default)]
    pub description: String,
}

#[derive(Debug, Deserialize)]
pub struct CreateColumnRequest {
    pub title: String,
    pub position: Option<i64>,
}

#[derive(Debug, Deserialize)]
pub struct UpdateColumnRequest {
    pub title: String,
    pub position: i64,
}

#[derive(Debug, Deserialize)]
pub struct CreateCardRequest {
    pub title: String,
    pub sprint_id: Option<String>,
    #[serde(default = "default_item_type")]
    pub item_type: String,
    #[serde(default)]
    pub description: String,
    #[serde(default = "default_priority")]
    pub priority: String,
    pub story_points: Option<i64>,
    #[serde(default)]
    pub labels: Vec<String>,
    #[serde(default)]
    pub assignee_ids: Vec<String>,
    pub position: Option<i64>,
}

#[derive(Debug, Deserialize)]
pub struct UpdateCardRequest {
    pub column_id: String,
    pub sprint_id: Option<String>,
    #[serde(default = "default_item_type")]
    pub item_type: String,
    pub title: String,
    #[serde(default)]
    pub description: String,
    #[serde(default = "default_priority")]
    pub priority: String,
    pub story_points: Option<i64>,
    #[serde(default)]
    pub labels: Vec<String>,
    #[serde(default)]
    pub assignee_ids: Vec<String>,
    pub position: i64,
}

#[derive(Debug, Deserialize)]
pub struct CreateSprintRequest {
    pub name: String,
    #[serde(default)]
    pub goal: String,
    #[serde(default = "default_sprint_status")]
    pub status: String,
    pub start_date: Option<String>,
    pub end_date: Option<String>,
}

#[derive(Debug, Deserialize)]
pub struct UpdateSprintRequest {
    pub name: String,
    #[serde(default)]
    pub goal: String,
    #[serde(default = "default_sprint_status")]
    pub status: String,
    pub start_date: Option<String>,
    pub end_date: Option<String>,
}

#[derive(Debug, Deserialize)]
pub struct CreateSubtaskRequest {
    pub title: String,
    #[serde(default)]
    pub assignee_ids: Vec<String>,
}

#[derive(Debug, Deserialize)]
pub struct UpdateSubtaskRequest {
    pub title: String,
    pub completed: bool,
    #[serde(default)]
    pub assignee_ids: Vec<String>,
}

fn default_priority() -> String {
    "medium".to_string()
}

fn default_item_type() -> String {
    "story".to_string()
}

fn default_sprint_status() -> String {
    "planned".to_string()
}

fn default_icon() -> String {
    "📋".to_string()
}

fn default_theme_hex() -> String {
    "#7C6AE6".to_string()
}

fn default_member_role() -> String {
    "editor".to_string()
}
