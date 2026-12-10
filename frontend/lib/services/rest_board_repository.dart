import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/auth_user.dart';
import '../models/board.dart';
import '../models/board_column.dart';
import '../models/board_member.dart';
import '../models/card_item.dart';
import '../models/sprint.dart';
import '../models/subtask.dart';
import 'board_repository.dart';

class RestBoardRepository implements BoardRepository {
  RestBoardRepository({
    required String baseUrl,
    this.token,
    http.Client? client,
  })  : _baseUrl = _normalizeBaseUrl(baseUrl),
        _client = client ?? http.Client();

  final String _baseUrl;
  String? token;
  final http.Client _client;

  static String _normalizeBaseUrl(String url) {
    final trimmed = url.trim();
    return trimmed.endsWith('/')
        ? trimmed.substring(0, trimmed.length - 1)
        : trimmed;
  }

  Uri _uri(String path) => Uri.parse('$_baseUrl$path');

  Map<String, String> get _headers => {
        'Content-Type': 'application/json',
        'Accept': 'application/json',
        if (token != null && token!.isNotEmpty)
          'Authorization': 'Bearer $token',
      };

  Future<AuthSession> register({
    required String name,
    required String email,
    required String password,
  }) async {
    final res = await _client.post(
      _uri('/api/auth/register'),
      headers: _headers,
      body: jsonEncode({
        'name': name,
        'email': email,
        'password': password,
      }),
    );
    final session = AuthSession.fromJson(_decodeMap(res));
    token = session.token;
    return session;
  }

  Future<AuthSession> login({
    required String email,
    required String password,
  }) async {
    final res = await _client.post(
      _uri('/api/auth/login'),
      headers: _headers,
      body: jsonEncode({
        'email': email,
        'password': password,
      }),
    );
    final session = AuthSession.fromJson(_decodeMap(res));
    token = session.token;
    return session;
  }

  Future<AuthUser> updateProfile({
    required String name,
    required String avatarUrl,
  }) async {
    final res = await _client.put(
      _uri('/api/auth/profile'),
      headers: _headers,
      body: jsonEncode({
        'name': name,
        'avatar_url': avatarUrl,
      }),
    );
    return AuthUser.fromJson(_decodeMap(res));
  }

  Future<void> logout() async {
    try {
      await _client.post(_uri('/api/auth/logout'), headers: _headers);
    } catch (_) {}
    token = null;
  }

  @override
  Future<bool> checkHealth() async {
    try {
      final response = await _client
          .get(_uri('/health'), headers: _headers)
          .timeout(const Duration(seconds: 4));
      return response.statusCode >= 200 && response.statusCode < 300;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<List<Board>> getBoards() async {
    final res = await _client.get(_uri('/api/boards'), headers: _headers);
    final decoded = _decodeJson(res);
    if (decoded is List) {
      return decoded
          .map((e) => Board.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList();
    }
    throw const ApiException('Expected JSON array from GET /api/boards');
  }

  @override
  Future<Board> getBoard(String boardId) async {
    final res =
        await _client.get(_uri('/api/boards/$boardId'), headers: _headers);
    return Board.fromJson(_decodeMap(res));
  }

  @override
  Future<Board> createBoard({
    required String title,
    String description = '',
    String icon = '📋',
  }) async {
    final res = await _client.post(
      _uri('/api/boards'),
      headers: _headers,
      body: jsonEncode({
        'title': title,
        'description': description,
        'icon': icon,
      }),
    );
    return Board.fromJson(_decodeMap(res));
  }

  @override
  Future<Board> updateBoard(Board board) async {
    final res = await _client.put(
      _uri('/api/boards/${board.id}'),
      headers: _headers,
      body: jsonEncode({
        'title': board.title,
        'description': board.description,
      }),
    );
    return Board.fromJson(_decodeMap(res));
  }

  @override
  Future<void> deleteBoard(String boardId) async {
    final res =
        await _client.delete(_uri('/api/boards/$boardId'), headers: _headers);
    _ensureSuccess(res);
  }

  @override
  Future<BoardColumn> createColumn({
    required String boardId,
    required String title,
    int? position,
  }) async {
    final res = await _client.post(
      _uri('/api/boards/$boardId/columns'),
      headers: _headers,
      body: jsonEncode({
        'title': title,
        'position': ?position,
      }),
    );
    return BoardColumn.fromJson(_decodeMap(res));
  }

  @override
  Future<BoardColumn> updateColumn(BoardColumn column) async {
    final res = await _client.put(
      _uri('/api/columns/${column.id}'),
      headers: _headers,
      body: jsonEncode({
        'title': column.title,
        'position': column.position,
      }),
    );
    return BoardColumn.fromJson(_decodeMap(res));
  }

  @override
  Future<void> deleteColumn(String columnId) async {
    final res =
        await _client.delete(_uri('/api/columns/$columnId'), headers: _headers);
    _ensureSuccess(res);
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
    final res = await _client.post(
      _uri('/api/columns/$columnId/cards'),
      headers: _headers,
      body: jsonEncode({
        'title': title,
        'sprint_id': sprintId,
        'item_type': itemType.name,
        'description': description,
        'priority': priority.name,
        'story_points': storyPoints,
        'labels': labels,
        'position': ?position,
      }),
    );
    return CardItem.fromJson(_decodeMap(res));
  }

  @override
  Future<CardItem> updateCard(CardItem card) async {
    final res = await _client.put(
      _uri('/api/cards/${card.id}'),
      headers: _headers,
      body: jsonEncode({
        'column_id': card.columnId,
        'sprint_id': card.sprintId,
        'item_type': card.itemType.name,
        'title': card.title,
        'description': card.description,
        'priority': card.priority.name,
        'story_points': card.storyPoints,
        'labels': card.labels,
        'assignee_ids': card.assignees.map((a) => a.id).toList(),
        'position': card.position,
      }),
    );
    return CardItem.fromJson(_decodeMap(res));
  }

  @override
  Future<void> deleteCard(String cardId) async {
    final res =
        await _client.delete(_uri('/api/cards/$cardId'), headers: _headers);
    _ensureSuccess(res);
  }

  @override
  Future<Sprint> createSprint({
    required String boardId,
    required String name,
    String goal = '',
    SprintStatus status = SprintStatus.planned,
  }) async {
    final res = await _client.post(
      _uri('/api/boards/$boardId/sprints'),
      headers: _headers,
      body: jsonEncode({
        'name': name,
        'goal': goal,
        'status': status.name,
      }),
    );
    return Sprint.fromJson(_decodeMap(res));
  }

  @override
  Future<Sprint> updateSprint(Sprint sprint) async {
    final res = await _client.put(
      _uri('/api/sprints/${sprint.id}'),
      headers: _headers,
      body: jsonEncode({
        'name': sprint.name,
        'goal': sprint.goal,
        'status': sprint.status.name,
      }),
    );
    return Sprint.fromJson(_decodeMap(res));
  }

  @override
  Future<void> deleteSprint(String sprintId) async {
    final res =
        await _client.delete(_uri('/api/sprints/$sprintId'), headers: _headers);
    _ensureSuccess(res);
  }

  @override
  Future<Subtask> createSubtask({
    required String cardId,
    required String title,
    List<String> assigneeIds = const [],
  }) async {
    final res = await _client.post(
      _uri('/api/cards/$cardId/subtasks'),
      headers: _headers,
      body: jsonEncode({'title': title, 'assignee_ids': assigneeIds}),
    );
    return Subtask.fromJson(_decodeMap(res));
  }

  @override
  Future<Subtask> updateSubtask(Subtask subtask) async {
    final res = await _client.put(
      _uri('/api/subtasks/${subtask.id}'),
      headers: _headers,
      body: jsonEncode({
        'title': subtask.title,
        'completed': subtask.completed,
        'assignee_ids': subtask.assignees.map((a) => a.id).toList(),
      }),
    );
    return Subtask.fromJson(_decodeMap(res));
  }

  @override
  Future<void> deleteSubtask(String subtaskId) async {
    final res = await _client.delete(
      _uri('/api/subtasks/$subtaskId'),
      headers: _headers,
    );
    _ensureSuccess(res);
  }

  Future<String> enableShareLink(String boardId) async {
    final res = await _client.post(
      _uri('/api/boards/$boardId/share'),
      headers: _headers,
    );
    final map = _decodeMap(res);
    return map['share_token'].toString();
  }

  Future<void> revokeShareLink(String boardId) async {
    final res = await _client.delete(
      _uri('/api/boards/$boardId/share'),
      headers: _headers,
    );
    _ensureSuccess(res);
  }

  Future<Board> getPublicBoard(String shareToken) async {
    final res = await _client.get(
      _uri('/api/public/boards/$shareToken'),
      headers: _headers,
    );
    return Board.fromJson(_decodeMap(res));
  }

  Future<List<BoardMember>> getBoardMembers(String boardId) async {
    final res = await _client.get(
      _uri('/api/boards/$boardId/members'),
      headers: _headers,
    );
    final decoded = _decodeJson(res);
    if (decoded is List) {
      return decoded
          .map((e) => BoardMember.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList();
    }
    return const [];
  }

  Future<BoardMember> addBoardMember(
    String boardId,
    String email,
    String role,
  ) async {
    final res = await _client.post(
      _uri('/api/boards/$boardId/members'),
      headers: _headers,
      body: jsonEncode({'email': email, 'role': role}),
    );
    return BoardMember.fromJson(_decodeMap(res));
  }

  Future<void> updateBoardMemberRole(
    String boardId,
    String userId,
    String role,
  ) async {
    final res = await _client.put(
      _uri('/api/boards/$boardId/members/$userId'),
      headers: _headers,
      body: jsonEncode({'role': role}),
    );
    _ensureSuccess(res);
  }

  Future<void> removeBoardMember(String boardId, String userId) async {
    final res = await _client.delete(
      _uri('/api/boards/$boardId/members/$userId'),
      headers: _headers,
    );
    _ensureSuccess(res);
  }

  void _ensureSuccess(http.Response res) {
    if (res.statusCode >= 200 && res.statusCode < 300) return;
    throw ApiException(
      res.body.isNotEmpty ? res.body : 'Request failed',
      statusCode: res.statusCode,
    );
  }

  dynamic _decodeJson(http.Response res) {
    _ensureSuccess(res);
    if (res.body.isEmpty) return null;
    return jsonDecode(res.body);
  }

  Map<String, dynamic> _decodeMap(http.Response res) {
    final decoded = _decodeJson(res);
    if (decoded is Map<String, dynamic>) return decoded;
    if (decoded is Map) return Map<String, dynamic>.from(decoded);
    throw const ApiException('Expected JSON object response');
  }
}
