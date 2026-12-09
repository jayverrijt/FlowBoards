# FlowBoards REST API Contract

Dit is het exacte REST API-contract (`GET`, `POST`, `PUT`, `DELETE`) waarop de Flutter frontend (`RestBoardRepository`) aansluit. Je kunt dit gebruiken als blauwdruk tijdens het bouwen van je Rust (Axum) backend.

Standaard base URL in de app-instellingen: `http://localhost:3000`

> **Tip voor Web & Rust:** Vergeet in Axum niet `tower_http::cors::CorsLayer` toe te voegen als je de Flutter Web app lokaal draait op een andere poort.

---

## Health

### `GET /health`
Controleert of de server bereikbaar is.
- **Response:** `200 OK`

---

## Boards

### `GET /api/boards`
Haalt alle boards op, inclusief geneste `columns` en `cards` (gesorteerd op `position`).
- **Response:** `200 OK`
```json
[
  {
    "id": "board-1",
    "title": "FlowBoards Roadmap",
    "description": "Fast Kanban",
    "created_at": "2026-12-09T21:00:00Z",
    "columns": [
      {
        "id": "col-1",
        "board_id": "board-1",
        "title": "Backlog",
        "position": 0,
        "cards": [
          {
            "id": "card-1",
            "column_id": "col-1",
            "title": "Implement Axum GET /api/boards",
            "description": "Return boards with nested columns and cards.",
            "priority": "high",
            "labels": ["rust", "api"],
            "position": 0
          }
        ]
      }
    ]
  }
]
```

### `GET /api/boards/:id`
Haalt één specifiek board op (zelfde objectstructuur als hierboven).

### `POST /api/boards`
Maakt een nieuw board aan.
- **Body:**
```json
{
  "title": "New Project",
  "description": "Optional description"
}
```
- **Response:** `201 Created` (het aangemaakte `Board` JSON-object)

### `PUT /api/boards/:id`
Werkt een board bij.
- **Body:**
```json
{
  "title": "Updated Title",
  "description": "Updated description"
}
```
- **Response:** `200 OK` (het bijgewerkte `Board` JSON-object)

### `DELETE /api/boards/:id`
Verwijdert een board.
- **Response:** `200 OK` of `204 No Content`

---

## Columns

### `POST /api/boards/:board_id/columns`
Voegt een kolom toe aan een board.
- **Body:**
```json
{
  "title": "In Progress",
  "position": 1
}
```
- **Response:** `201 Created` (`BoardColumn` JSON-object)

### `PUT /api/columns/:id`
Werkt titel of positie van een kolom bij.
- **Body:**
```json
{
  "title": "Review",
  "position": 2
}
```
- **Response:** `200 OK` (`BoardColumn` JSON-object)

### `DELETE /api/columns/:id`
Verwijdert een kolom (en idealiter de cards daarin).
- **Response:** `200 OK` of `204 No Content`

---

## Cards

### `POST /api/columns/:column_id/cards`
Maakt een nieuwe card aan in een kolom.
- **Body:**
```json
{
  "title": "Build REST API",
  "description": "Use Axum + SQLx",
  "priority": "high",
  "labels": ["rust", "backend"],
  "position": 0
}
```
(`priority` is een van: `"low"`, `"medium"`, `"high"`, `"urgent"`)
- **Response:** `201 Created` (`CardItem` JSON-object)

### `PUT /api/cards/:id`
Werkt een card bij (inclusief verplaatsen naar een andere `column_id` en/of `position`).
- **Body:**
```json
{
  "column_id": "col-2",
  "title": "Build REST API",
  "description": "Use Axum + SQLx",
  "priority": "urgent",
  "labels": ["rust", "backend"],
  "position": 0
}
```
- **Response:** `200 OK` (`CardItem` JSON-object)

### `DELETE /api/cards/:id`
Verwijdert een card.
- **Response:** `200 OK` of `204 No Content`
