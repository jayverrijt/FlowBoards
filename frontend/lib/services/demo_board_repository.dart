import '../models/board.dart';
import '../models/board_column.dart';
import '../models/card_item.dart';
import '../models/sprint.dart';
import '../models/subtask.dart';
import 'board_repository.dart';

class DemoBoardRepository implements BoardRepository {
  DemoBoardRepository() {
    _seed();
  }

  final List<Board> _boards = [];
  int _nextId = 100;
  int _nextCardNumber = 7;

  String _genId(String prefix) => '$prefix-${_nextId++}';

  void _seed() {
    final now = DateTime.now();
    _boards.addAll([
      Board(
        id: 'board-1',
        title: 'Workspace',
        description: 'Fast, local-first Kanban workspace',
        icon: '⚡',
        themeHex: '#7C6AE6',
        createdAt: now,
        sprints: const [
          Sprint(
            id: 'sprint-1',
            boardId: 'board-1',
            name: 'Sprint 1',
            goal: 'Ship FlowBoards MVP with Sprints, Story Points & Subtasks',
            status: SprintStatus.active,
          ),
          Sprint(
            id: 'sprint-2',
            boardId: 'board-1',
            name: 'Sprint 2',
            goal: 'Mobile polish & offline sync',
            status: SprintStatus.planned,
          ),
        ],
        columns: [
          BoardColumn(
            id: 'col-1',
            boardId: 'board-1',
            title: 'Backlog',
            position: 0,
            cards: [
              CardItem(
                id: 'card-1',
                columnId: 'col-1',
                sprintId: 'sprint-1',
                itemKey: 'FLOW-1',
                itemType: CardType.story,
                title: 'Implement Axum GET /api/boards',
                description:
                    'Return all boards with nested columns, sprints, and cards.',
                priority: CardPriority.high,
                storyPoints: 5,
                labels: const ['rust', 'api'],
                subtasks: const [
                  Subtask(
                    id: 'sub-1',
                    cardId: 'card-1',
                    title: 'Define SQLite tables',
                    completed: true,
                    position: 0,
                  ),
                  Subtask(
                    id: 'sub-2',
                    cardId: 'card-1',
                    title: 'Wire Axum handlers',
                    completed: false,
                    position: 1,
                  ),
                ],
                dueDate: now.add(const Duration(days: 2)),
                position: 0,
                createdAt: now,
              ),
              CardItem(
                id: 'card-2',
                columnId: 'col-1',
                sprintId: 'sprint-2',
                itemKey: 'FLOW-2',
                itemType: CardType.task,
                title: 'Add SQLite migrations with SQLx',
                description:
                    'Create tables for boards, columns, and cards with foreign keys.',
                priority: CardPriority.medium,
                storyPoints: 3,
                labels: const ['database', 'rust'],
                position: 1,
                createdAt: now,
              ),
            ],
          ),
          BoardColumn(
            id: 'col-2',
            boardId: 'board-1',
            title: 'In Progress',
            position: 1,
            cards: [
              CardItem(
                id: 'card-3',
                columnId: 'col-2',
                sprintId: 'sprint-1',
                itemKey: 'FLOW-3',
                itemType: CardType.bug,
                title: 'Fix Esc dialog dispose animation',
                description: 'Owned controller in StatefulWidget.',
                priority: CardPriority.urgent,
                storyPoints: 2,
                labels: const ['flutter', 'bugfix'],
                dueDate: now.add(const Duration(days: 1)),
                position: 0,
                createdAt: now,
              ),
            ],
          ),
          BoardColumn(
            id: 'col-3',
            boardId: 'board-1',
            title: 'In Review',
            position: 2,
            cards: [
              CardItem(
                id: 'card-4',
                columnId: 'col-3',
                sprintId: 'sprint-1',
                itemKey: 'FLOW-4',
                itemType: CardType.improvement,
                title: 'Verify CORS headers for Flutter Web',
                description:
                    'Ensure tower-http CorsLayer allows GET/POST/PUT/DELETE from localhost.',
                priority: CardPriority.medium,
                storyPoints: 1,
                labels: const ['web', 'api'],
                position: 0,
                createdAt: now,
              ),
            ],
          ),
          BoardColumn(
            id: 'col-4',
            boardId: 'board-1',
            title: 'Done',
            position: 3,
            cards: [
              CardItem(
                id: 'card-5',
                columnId: 'col-4',
                sprintId: 'sprint-1',
                itemKey: 'FLOW-5',
                itemType: CardType.epic,
                title: 'Setup 5-platform Flutter workspace',
                description: 'iOS, Android, macOS, Windows, and Web enabled.',
                priority: CardPriority.low,
                storyPoints: 8,
                labels: const ['setup'],
                position: 0,
                createdAt: now,
              ),
            ],
          ),
        ],
      ),
      Board(
        id: 'board-2',
        title: 'Rust API',
        description: 'Axum + SQLite backend milestones',
        icon: '🦀',
        themeHex: '#0EA5E9',
        createdAt: now,
        columns: [
          BoardColumn(
            id: 'col-5',
            boardId: 'board-2',
            title: 'Backlog',
            position: 0,
            cards: [
              CardItem(
                id: 'card-6',
                columnId: 'col-5',
                itemKey: 'RUST-1',
                itemType: CardType.story,
                title: 'Add WebSocket live sync',
                description: 'Broadcast card mutations to connected clients.',
                priority: CardPriority.high,
                storyPoints: 5,
                labels: const ['rust', 'realtime'],
                position: 0,
                createdAt: now,
              ),
            ],
          ),
          const BoardColumn(
            id: 'col-6',
            boardId: 'board-2',
            title: 'Done',
            position: 1,
            cards: [],
          ),
        ],
      ),
    ]);
  }

  @override
  Future<bool> checkHealth() async => true;

  @override
  Future<List<Board>> getBoards() async => List<Board>.unmodifiable(_boards);

  @override
  Future<Board> getBoard(String boardId) async =>
      _boards.firstWhere((b) => b.id == boardId);

  @override
  Future<Board> createBoard({
    required String title,
    String description = '',
    String icon = '📋',
  }) async {
    final boardId = _genId('board');
    final board = Board(
      id: boardId,
      title: title,
      description: description,
      icon: icon,
      themeHex: '#10B981',
      createdAt: DateTime.now(),
      columns: [
        BoardColumn(
            id: _genId('col'), boardId: boardId, title: 'To Do', position: 0),
        BoardColumn(
            id: _genId('col'),
            boardId: boardId,
            title: 'In Progress',
            position: 1),
        BoardColumn(
            id: _genId('col'),
            boardId: boardId,
            title: 'In Review',
            position: 2),
        BoardColumn(
            id: _genId('col'), boardId: boardId, title: 'Done', position: 3),
      ],
    );
    _boards.add(board);
    return board;
  }

  @override
  Future<Board> updateBoard(Board board) async {
    final idx = _boards.indexWhere((b) => b.id == board.id);
    if (idx != -1) _boards[idx] = board;
    return board;
  }

  @override
  Future<void> deleteBoard(String boardId) async {
    _boards.removeWhere((b) => b.id == boardId);
  }

  @override
  Future<BoardColumn> createColumn({
    required String boardId,
    required String title,
    int? position,
  }) async {
    final bIdx = _boards.indexWhere((b) => b.id == boardId);
    if (bIdx == -1) throw const ApiException('Board not found', statusCode: 404);

    final board = _boards[bIdx];
    final col = BoardColumn(
      id: _genId('col'),
      boardId: boardId,
      title: title,
      position: position ?? board.columns.length,
    );
    _boards[bIdx] = board.copyWith(columns: [...board.columns, col]);
    return col;
  }

  @override
  Future<BoardColumn> updateColumn(BoardColumn column) async {
    for (var bIdx = 0; bIdx < _boards.length; bIdx++) {
      final cols = [..._boards[bIdx].columns];
      final cIdx = cols.indexWhere((c) => c.id == column.id);
      if (cIdx != -1) {
        cols[cIdx] = column;
        _boards[bIdx] = _boards[bIdx].copyWith(columns: cols);
        return column;
      }
    }
    throw const ApiException('Column not found', statusCode: 404);
  }

  @override
  Future<void> deleteColumn(String columnId) async {
    for (var bIdx = 0; bIdx < _boards.length; bIdx++) {
      final cols =
          _boards[bIdx].columns.where((c) => c.id != columnId).toList();
      _boards[bIdx] = _boards[bIdx].copyWith(columns: cols);
    }
  }

  @override
  Future<CardItem> createCard({
    required String columnId,
    required String title,
    String? sprintId,
    CardType itemType = CardType.story,
    String description = '',
    CardPriority priority = CardPriority.medium,
    int? storyPoints,
    List<String> labels = const [],
    int? position,
  }) async {
    for (var bIdx = 0; bIdx < _boards.length; bIdx++) {
      final cols = [..._boards[bIdx].columns];
      final cIdx = cols.indexWhere((c) => c.id == columnId);
      if (cIdx != -1) {
        final col = cols[cIdx];
        final card = CardItem(
          id: _genId('card'),
          columnId: columnId,
          sprintId: sprintId,
          itemKey: 'FLOW-${_nextCardNumber++}',
          itemType: itemType,
          title: title,
          description: description,
          priority: priority,
          storyPoints: storyPoints,
          labels: labels,
          position: position ?? col.cards.length,
          createdAt: DateTime.now(),
        );
        cols[cIdx] = col.copyWith(cards: [...col.cards, card]);
        _boards[bIdx] = _boards[bIdx].copyWith(columns: cols);
        return card;
      }
    }
    throw const ApiException('Column not found', statusCode: 404);
  }

  @override
  Future<CardItem> updateCard(CardItem card) async {
    CardItem? existing;
    for (var bIdx = 0; bIdx < _boards.length; bIdx++) {
      final cols = [..._boards[bIdx].columns];
      var changed = false;
      for (var cIdx = 0; cIdx < cols.length; cIdx++) {
        final idx = cols[cIdx].cards.indexWhere((item) => item.id == card.id);
        if (idx != -1) {
          existing = cols[cIdx].cards[idx];
          final updatedCards = [...cols[cIdx].cards]..removeAt(idx);
          cols[cIdx] = cols[cIdx].copyWith(cards: updatedCards);
          changed = true;
        }
      }
      if (changed) {
        _boards[bIdx] = _boards[bIdx].copyWith(columns: cols);
      }
    }

    if (existing == null) {
      throw const ApiException('Card not found', statusCode: 404);
    }

    for (var bIdx = 0; bIdx < _boards.length; bIdx++) {
      final cols = [..._boards[bIdx].columns];
      final targetIdx = cols.indexWhere((c) => c.id == card.columnId);
      if (targetIdx != -1) {
        final targetCards = [...cols[targetIdx].cards];
        final insertAt = card.position.clamp(0, targetCards.length);
        targetCards.insert(insertAt, card.copyWith(updatedAt: DateTime.now()));
        for (var i = 0; i < targetCards.length; i++) {
          targetCards[i] = targetCards[i].copyWith(position: i);
        }
        cols[targetIdx] = cols[targetIdx].copyWith(cards: targetCards);
        _boards[bIdx] = _boards[bIdx].copyWith(columns: cols);
        return card;
      }
    }

    throw const ApiException('Target column not found', statusCode: 404);
  }

  @override
  Future<void> deleteCard(String cardId) async {
    for (var bIdx = 0; bIdx < _boards.length; bIdx++) {
      final cols = _boards[bIdx].columns.map((col) {
        return col.copyWith(
          cards: col.cards.where((c) => c.id != cardId).toList(),
        );
      }).toList();
      _boards[bIdx] = _boards[bIdx].copyWith(columns: cols);
    }
  }

  @override
  Future<Sprint> createSprint({
    required String boardId,
    required String name,
    String goal = '',
    SprintStatus status = SprintStatus.planned,
  }) async {
    final bIdx = _boards.indexWhere((b) => b.id == boardId);
    if (bIdx == -1) throw const ApiException('Board not found', statusCode: 404);
    final sprint = Sprint(
      id: _genId('sprint'),
      boardId: boardId,
      name: name,
      goal: goal,
      status: status,
    );
    _boards[bIdx] =
        _boards[bIdx].copyWith(sprints: [..._boards[bIdx].sprints, sprint]);
    return sprint;
  }

  @override
  Future<Sprint> updateSprint(Sprint sprint) async {
    for (var bIdx = 0; bIdx < _boards.length; bIdx++) {
      final sprints = [..._boards[bIdx].sprints];
      final idx = sprints.indexWhere((s) => s.id == sprint.id);
      if (idx != -1) {
        sprints[idx] = sprint;
        _boards[bIdx] = _boards[bIdx].copyWith(sprints: sprints);
        return sprint;
      }
    }
    throw const ApiException('Sprint not found', statusCode: 404);
  }

  @override
  Future<void> deleteSprint(String sprintId) async {
    for (var bIdx = 0; bIdx < _boards.length; bIdx++) {
      final sprints =
          _boards[bIdx].sprints.where((s) => s.id != sprintId).toList();
      _boards[bIdx] = _boards[bIdx].copyWith(sprints: sprints);
    }
  }

  @override
  Future<Subtask> createSubtask({
    required String cardId,
    required String title,
    List<String> assigneeIds = const [],
  }) async {
    for (var bIdx = 0; bIdx < _boards.length; bIdx++) {
      final cols = [..._boards[bIdx].columns];
      for (var cIdx = 0; cIdx < cols.length; cIdx++) {
        final cards = [...cols[cIdx].cards];
        final cardIdx = cards.indexWhere((c) => c.id == cardId);
        if (cardIdx != -1) {
          final card = cards[cardIdx];
          final sub = Subtask(
            id: _genId('sub'),
            cardId: cardId,
            title: title,
            position: card.subtasks.length,
          );
          cards[cardIdx] = card.copyWith(subtasks: [...card.subtasks, sub]);
          cols[cIdx] = cols[cIdx].copyWith(cards: cards);
          _boards[bIdx] = _boards[bIdx].copyWith(columns: cols);
          return sub;
        }
      }
    }
    throw const ApiException('Card not found', statusCode: 404);
  }

  @override
  Future<Subtask> updateSubtask(Subtask subtask) async {
    for (var bIdx = 0; bIdx < _boards.length; bIdx++) {
      final cols = [..._boards[bIdx].columns];
      for (var cIdx = 0; cIdx < cols.length; cIdx++) {
        final cards = [...cols[cIdx].cards];
        final cardIdx = cards.indexWhere((c) => c.id == subtask.cardId);
        if (cardIdx != -1) {
          final card = cards[cardIdx];
          final subs = card.subtasks
              .map((s) => s.id == subtask.id ? subtask : s)
              .toList();
          cards[cardIdx] = card.copyWith(subtasks: subs);
          cols[cIdx] = cols[cIdx].copyWith(cards: cards);
          _boards[bIdx] = _boards[bIdx].copyWith(columns: cols);
          return subtask;
        }
      }
    }
    throw const ApiException('Subtask not found', statusCode: 404);
  }

  @override
  Future<void> deleteSubtask(String subtaskId) async {
    for (var bIdx = 0; bIdx < _boards.length; bIdx++) {
      final cols = [..._boards[bIdx].columns];
      for (var cIdx = 0; cIdx < cols.length; cIdx++) {
        final cards = cols[cIdx].cards.map((card) {
          return card.copyWith(
            subtasks:
                card.subtasks.where((s) => s.id != subtaskId).toList(),
          );
        }).toList();
        cols[cIdx] = cols[cIdx].copyWith(cards: cards);
      }
      _boards[bIdx] = _boards[bIdx].copyWith(columns: cols);
    }
  }
}
