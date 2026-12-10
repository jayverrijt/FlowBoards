import '../models/board.dart';
import '../models/board_column.dart';
import '../models/card_item.dart';
import '../models/sprint.dart';
import '../models/subtask.dart';

class ApiException implements Exception {
  const ApiException(this.message, {this.statusCode});

  final String message;
  final int? statusCode;

  @override
  String toString() =>
      statusCode != null ? 'ApiException($statusCode): $message' : message;
}

abstract class BoardRepository {
  Future<bool> checkHealth();

  Future<List<Board>> getBoards();
  Future<Board> getBoard(String boardId);
  Future<Board> createBoard({
    required String title,
    String description = '',
    String icon = '📋',
  });
  Future<Board> updateBoard(Board board);
  Future<void> deleteBoard(String boardId);

  Future<BoardColumn> createColumn({
    required String boardId,
    required String title,
    int? position,
  });
  Future<BoardColumn> updateColumn(BoardColumn column);
  Future<void> deleteColumn(String columnId);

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
  });
  Future<CardItem> updateCard(CardItem card);
  Future<void> deleteCard(String cardId);

  Future<Sprint> createSprint({
    required String boardId,
    required String name,
    String goal = '',
    SprintStatus status = SprintStatus.planned,
  });
  Future<Sprint> updateSprint(Sprint sprint);
  Future<void> deleteSprint(String sprintId);

  Future<Subtask> createSubtask({
    required String cardId,
    required String title,
    List<String> assigneeIds = const [],
  });
  Future<Subtask> updateSubtask(Subtask subtask);
  Future<void> deleteSubtask(String subtaskId);
}
