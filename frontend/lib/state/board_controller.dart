import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/auth_user.dart';
import '../models/board.dart';
import '../models/board_column.dart';
import '../models/board_member.dart';
import '../models/card_item.dart';
import '../models/sprint.dart';
import '../models/subtask.dart';
import '../services/board_repository.dart';
import '../services/demo_board_repository.dart';
import '../services/rest_board_repository.dart';

enum BoardViewMode { kanban, list }

enum SidebarSection { home, workItems, overview, sprints }

class CardHistoryEntry {
  const CardHistoryEntry({
    required this.timestamp,
    required this.summary,
  });

  final DateTime timestamp;
  final String summary;
}

class BoardController extends ChangeNotifier {
  BoardController({
    BoardRepository? initialRepository,
    bool startInDemoMode = true,
    bool startAuthenticated = false,
    String initialApiUrl = '',
  })  : _demoRepo = DemoBoardRepository(),
        _useDemoMode = startInDemoMode,
        _isAuthenticated = startAuthenticated,
        _apiBaseUrl = initialApiUrl {
    _repo = initialRepository ??
        (startInDemoMode
            ? _demoRepo
            : RestBoardRepository(baseUrl: initialApiUrl));
  }

  final DemoBoardRepository _demoRepo;
  late BoardRepository _repo;

  bool _useDemoMode;
  bool _isAuthenticated;
  AuthUser? _currentUser;
  String _apiBaseUrl;
  bool _isLoading = false;
  bool? _apiHealthy;
  String? _errorMessage;

  List<Board> _boards = [];
  String? _selectedBoardId;
  String? _selectedCardId;
  String _searchQuery = '';
  CardPriority? _priorityFilter;
  String? _labelFilter;
  String? _sprintFilter; // null = all, 'backlog' = no sprint, or sprint.id
  ThemeMode _themeMode = ThemeMode.light;
  BoardViewMode _viewMode = BoardViewMode.kanban;
  SidebarSection _section = SidebarSection.home;
  bool _sidebarCollapsed = false;

  final Map<String, List<CardHistoryEntry>> _history = {};
  final Map<String, Set<String>> _customLabels = {};

  bool get useDemoMode => _useDemoMode;
  bool get isAuthenticated => _isAuthenticated;
  AuthUser? get currentUser => _currentUser;
  String get apiBaseUrl => _apiBaseUrl;
  bool get isLoading => _isLoading;
  bool? get apiHealthy => _apiHealthy;
  String? get errorMessage => _errorMessage;
  List<Board> get boards => _boards;
  String get searchQuery => _searchQuery;
  CardPriority? get priorityFilter => _priorityFilter;
  String? get labelFilter => _labelFilter;
  String? get sprintFilter => _sprintFilter;
  ThemeMode get themeMode => _themeMode;
  BoardViewMode get viewMode => _viewMode;
  SidebarSection get section => _section;
  bool get sidebarCollapsed => _sidebarCollapsed;

  Board? get activeBoard {
    if (_boards.isEmpty) return null;
    if (_selectedBoardId == null) return _boards.first;
    return _boards.firstWhere(
      (b) => b.id == _selectedBoardId,
      orElse: () => _boards.first,
    );
  }

  CardItem? get selectedCard {
    if (_selectedCardId == null) return null;
    for (final board in _boards) {
      for (final col in board.columns) {
        for (final card in col.cards) {
          if (card.id == _selectedCardId) return card;
        }
      }
    }
    return null;
  }

  List<String> labelsForBoard(Board? board) {
    if (board == null) return const [];
    final set = <String>{...?_customLabels[board.id]};
    for (final col in board.columns) {
      for (final c in col.cards) {
        set.addAll(c.labels);
      }
    }
    return set.toList()..sort();
  }

  void addLabel(String boardId, String label) {
    final trimmed = label.trim();
    if (trimmed.isEmpty) return;
    _customLabels.putIfAbsent(boardId, () => <String>{}).add(trimmed);
    notifyListeners();
  }

  Future<void> renameLabel(
    String boardId,
    String oldName,
    String newName,
  ) async {
    final trimmed = newName.trim();
    if (trimmed.isEmpty || trimmed == oldName) return;

    final custom = _customLabels[boardId];
    if (custom != null && custom.remove(oldName)) {
      custom.add(trimmed);
    }

    final board = _boards.where((b) => b.id == boardId).firstOrNull;
    if (board != null) {
      for (final col in board.columns) {
        for (final card in col.cards) {
          if (card.labels.contains(oldName)) {
            final updated = card.labels
                .map((l) => l == oldName ? trimmed : l)
                .toSet()
                .toList();
            await _repo.updateCard(card.copyWith(labels: updated));
          }
        }
      }
    }
    if (_labelFilter == oldName) _labelFilter = trimmed;
    await loadBoards();
  }

  Future<void> deleteLabel(String boardId, String label) async {
    _customLabels[boardId]?.remove(label);
    final board = _boards.where((b) => b.id == boardId).firstOrNull;
    if (board != null) {
      for (final col in board.columns) {
        for (final card in col.cards) {
          if (card.labels.contains(label)) {
            final updated = card.labels.where((l) => l != label).toList();
            await _repo.updateCard(card.copyWith(labels: updated));
          }
        }
      }
    }
    if (_labelFilter == label) _labelFilter = null;
    await loadBoards();
  }

  Future<void> assignCardToSprint(CardItem card, String? sprintId) async {
    await updateCard(
      card.copyWith(sprintId: sprintId, clearSprint: sprintId == null),
    );
  }

  List<CardHistoryEntry> historyFor(String cardId) =>
      _history[cardId] ?? const [];

  void _recordHistory(String cardId, String summary) {
    final list = _history.putIfAbsent(cardId, () => []);
    list.insert(
      0,
      CardHistoryEntry(timestamp: DateTime.now(), summary: summary),
    );
  }

  List<CardItem> filterCards(List<CardItem> cards) {
    return cards.where((card) {
      if (_sprintFilter == 'backlog' && card.sprintId != null) {
        return false;
      }
      if (_sprintFilter != null &&
          _sprintFilter != 'backlog' &&
          card.sprintId != _sprintFilter) {
        return false;
      }
      if (_priorityFilter != null && card.priority != _priorityFilter) {
        return false;
      }
      if (_labelFilter != null && !card.labels.contains(_labelFilter)) {
        return false;
      }
      if (_searchQuery.trim().isNotEmpty) {
        final q = _searchQuery.toLowerCase();
        final inTitle = card.title.toLowerCase().contains(q);
        final inKey = card.itemKey.toLowerCase().contains(q);
        final inDesc = card.description.toLowerCase().contains(q);
        final inLabels = card.labels.any((l) => l.toLowerCase().contains(q));
        if (!inTitle && !inKey && !inDesc && !inLabels) return false;
      }
      return true;
    }).toList();
  }

  void toggleTheme() {
    _themeMode =
        _themeMode == ThemeMode.dark ? ThemeMode.light : ThemeMode.dark;
    notifyListeners();
  }

  void toggleSidebar() {
    _sidebarCollapsed = !_sidebarCollapsed;
    notifyListeners();
  }

  void setViewMode(BoardViewMode mode) {
    _viewMode = mode;
    notifyListeners();
  }

  void setSection(SidebarSection section) {
    _section = section;
    notifyListeners();
  }

  void selectCard(CardItem? card) {
    _selectedCardId = card?.id;
    notifyListeners();
  }

  void setSearchQuery(String query) {
    _searchQuery = query;
    notifyListeners();
  }

  void setPriorityFilter(CardPriority? priority) {
    _priorityFilter = priority;
    notifyListeners();
  }

  void setLabelFilter(String? label) {
    _labelFilter = label;
    notifyListeners();
  }

  void setSprintFilter(String? sprintId) {
    _sprintFilter = sprintId;
    notifyListeners();
  }

  void selectBoard(String boardId) {
    _selectedBoardId = boardId;
    _selectedCardId = null;
    _labelFilter = null;
    _sprintFilter = null;
    if (_section == SidebarSection.home) {
      _section = SidebarSection.workItems;
    }
    notifyListeners();
  }

  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }

  Future<void> initAndAutoConnect() async {
    final repo = RestBoardRepository(baseUrl: _apiBaseUrl);
    final healthy = await repo.checkHealth();
    if (healthy) {
      _useDemoMode = false;
      _repo = repo;
      _apiHealthy = true;
    }
    await loadBoards();
  }

  static const _kLastUrlKey = 'last_server_url';
  static const _kTokenKey = 'auth_token';
  static const _kUserIdKey = 'auth_user_id';
  static const _kUserNameKey = 'auth_user_name';
  static const _kUserEmailKey = 'auth_user_email';

  Future<void> restoreSession() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final savedUrl = prefs.getString(_kLastUrlKey) ?? '';
      if (savedUrl.isNotEmpty) {
        _apiBaseUrl = savedUrl;
      }
      final token = prefs.getString(_kTokenKey);
      final userId = prefs.getString(_kUserIdKey);
      final userName = prefs.getString(_kUserNameKey);
      final userEmail = prefs.getString(_kUserEmailKey);

      if (savedUrl.isNotEmpty &&
          token != null &&
          token.isNotEmpty &&
          userId != null) {
        _repo = RestBoardRepository(baseUrl: savedUrl, token: token);
        _useDemoMode = false;
        _currentUser = AuthUser(
          id: userId,
          name: userName ?? 'User',
          email: userEmail ?? '',
        );
        _isAuthenticated = true;
        _apiHealthy = true;
        notifyListeners();
        await loadBoards();
      } else {
        notifyListeners();
      }
    } catch (_) {}
  }

  Future<void> _persistSession(String serverUrl, AuthSession session) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_kLastUrlKey, serverUrl);
      await prefs.setString(_kTokenKey, session.token);
      await prefs.setString(_kUserIdKey, session.user.id);
      await prefs.setString(_kUserNameKey, session.user.name);
      await prefs.setString(_kUserEmailKey, session.user.email);
    } catch (_) {}
  }

  Future<void> login({
    required String serverUrl,
    required String email,
    required String password,
  }) async {
    final cleanUrl = serverUrl.trim();
    if (cleanUrl.isEmpty) {
      throw const ApiException('Please enter a Server URL');
    }
    final rest = RestBoardRepository(baseUrl: cleanUrl);
    final session = await rest.login(email: email.trim(), password: password);
    _apiBaseUrl = cleanUrl;
    _useDemoMode = false;
    _repo = rest;
    _currentUser = session.user;
    _apiHealthy = true;
    _isAuthenticated = true;
    await _persistSession(cleanUrl, session);
    await loadBoards();
  }

  Future<void> register({
    required String serverUrl,
    required String name,
    required String email,
    required String password,
  }) async {
    final cleanUrl = serverUrl.trim();
    if (cleanUrl.isEmpty) {
      throw const ApiException('Please enter a Server URL');
    }
    final rest = RestBoardRepository(baseUrl: cleanUrl);
    final session = await rest.register(
      name: name.trim(),
      email: email.trim(),
      password: password,
    );
    _apiBaseUrl = cleanUrl;
    _useDemoMode = false;
    _repo = rest;
    _currentUser = session.user;
    _apiHealthy = true;
    _isAuthenticated = true;
    await _persistSession(cleanUrl, session);
    await loadBoards();
  }

  Future<void> continueOfflineDemo() async {
    _useDemoMode = true;
    _repo = _demoRepo;
    _currentUser = const AuthUser(
      id: 'demo',
      name: 'Demo User',
      email: 'demo@flowboards.local',
    );
    _isAuthenticated = true;
    await loadBoards();
  }

  Future<void> logout() async {
    if (_repo is RestBoardRepository) {
      await (_repo as RestBoardRepository).logout();
    }
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_kTokenKey);
      await prefs.remove(_kUserIdKey);
      await prefs.remove(_kUserNameKey);
      await prefs.remove(_kUserEmailKey);
      // Intentionally keep _kLastUrlKey so the last used URL stays remembered.
    } catch (_) {}
    _isAuthenticated = false;
    _currentUser = null;
    _boards = [];
    _selectedBoardId = null;
    _selectedCardId = null;
    notifyListeners();
  }

  Future<void> loadBoards() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      _boards = await _repo.getBoards();
      if (_boards.isNotEmpty &&
          (_selectedBoardId == null ||
              !_boards.any((b) => b.id == _selectedBoardId))) {
        _selectedBoardId = _boards.first.id;
      }
      if (!_useDemoMode) {
        _apiHealthy = true;
      }
    } catch (e) {
      _errorMessage = e.toString();
      if (!_useDemoMode) {
        _apiHealthy = false;
      }
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> testConnection(String url) async {
    final repo = RestBoardRepository(baseUrl: url);
    final healthy = await repo.checkHealth();
    _apiHealthy = healthy;
    notifyListeners();
    return healthy;
  }

  Future<void> configureBackend({
    required bool useDemoMode,
    required String apiBaseUrl,
  }) async {
    _useDemoMode = useDemoMode;
    _apiBaseUrl = apiBaseUrl.trim();
    _repo =
        useDemoMode ? _demoRepo : RestBoardRepository(baseUrl: _apiBaseUrl);
    _apiHealthy = useDemoMode ? null : await _repo.checkHealth();
    _selectedCardId = null;
    await loadBoards();
  }

  Future<void> createBoard({
    required String title,
    String description = '',
    String icon = '📋',
  }) async {
    try {
      final created = await _repo.createBoard(
        title: title,
        description: description,
        icon: icon,
      );
      _selectedBoardId = created.id;
      _section = SidebarSection.workItems;
      await loadBoards();
    } catch (e) {
      _errorMessage = e.toString();
      notifyListeners();
    }
  }

  Future<void> renameBoard(Board board, String newTitle) async {
    try {
      await _repo.updateBoard(board.copyWith(title: newTitle));
      await loadBoards();
    } catch (e) {
      _errorMessage = e.toString();
      notifyListeners();
    }
  }

  Future<void> deleteBoard(String boardId) async {
    try {
      await _repo.deleteBoard(boardId);
      if (_selectedBoardId == boardId) {
        _selectedBoardId = null;
      }
      await loadBoards();
    } catch (e) {
      _errorMessage = e.toString();
      notifyListeners();
    }
  }

  Future<void> createColumn({
    required String boardId,
    required String title,
  }) async {
    try {
      await _repo.createColumn(boardId: boardId, title: title);
      await loadBoards();
    } catch (e) {
      _errorMessage = e.toString();
      notifyListeners();
    }
  }

  Future<void> renameColumn(BoardColumn column, String newTitle) async {
    try {
      await _repo.updateColumn(column.copyWith(title: newTitle));
      await loadBoards();
    } catch (e) {
      _errorMessage = e.toString();
      notifyListeners();
    }
  }

  Future<void> deleteColumn(String columnId) async {
    try {
      await _repo.deleteColumn(columnId);
      await loadBoards();
    } catch (e) {
      _errorMessage = e.toString();
      notifyListeners();
    }
  }

  Future<void> createCard({
    required String columnId,
    required String title,
    String? sprintId,
    CardType itemType = CardType.story,
    String description = '',
    CardPriority priority = CardPriority.medium,
    int? storyPoints,
    List<String> labels = const [],
  }) async {
    try {
      final created = await _repo.createCard(
        columnId: columnId,
        title: title,
        sprintId: sprintId,
        itemType: itemType,
        description: description,
        priority: priority,
        storyPoints: storyPoints,
        labels: labels,
      );
      _recordHistory(created.id, 'Created "${created.title}"');
      await loadBoards();
    } catch (e) {
      _errorMessage = e.toString();
      notifyListeners();
    }
  }

  Future<void> updateCard(CardItem card) async {
    try {
      await _repo.updateCard(card);
      _recordHistory(card.id, 'Updated details (${card.priority.label})');
      await loadBoards();
    } catch (e) {
      _errorMessage = e.toString();
      notifyListeners();
    }
  }

  Future<void> moveCard({
    required CardItem card,
    required String targetColumnId,
    required int targetPosition,
  }) async {
    if (card.columnId == targetColumnId && card.position == targetPosition) {
      return;
    }
    try {
      await _repo.updateCard(
        card.copyWith(columnId: targetColumnId, position: targetPosition),
      );
      final targetName = activeBoard?.columns
              .where((c) => c.id == targetColumnId)
              .map((c) => c.title)
              .firstOrNull ??
          'column';
      _recordHistory(card.id, 'Moved to $targetName');
      await loadBoards();
    } catch (e) {
      _errorMessage = e.toString();
      notifyListeners();
    }
  }

  Future<void> deleteCard(String cardId) async {
    try {
      await _repo.deleteCard(cardId);
      if (_selectedCardId == cardId) {
        _selectedCardId = null;
      }
      await loadBoards();
    } catch (e) {
      _errorMessage = e.toString();
      notifyListeners();
    }
  }

  Future<void> createSprint({
    required String boardId,
    required String name,
    String goal = '',
    SprintStatus status = SprintStatus.active,
  }) async {
    try {
      final sprint = await _repo.createSprint(
        boardId: boardId,
        name: name,
        goal: goal,
        status: status,
      );
      _sprintFilter = sprint.id;
      await loadBoards();
    } catch (e) {
      _errorMessage = e.toString();
      notifyListeners();
    }
  }

  Future<void> updateSprint(Sprint sprint) async {
    try {
      await _repo.updateSprint(sprint);
      await loadBoards();
    } catch (e) {
      _errorMessage = e.toString();
      notifyListeners();
    }
  }

  Future<void> deleteSprint(String sprintId) async {
    try {
      await _repo.deleteSprint(sprintId);
      if (_sprintFilter == sprintId) _sprintFilter = null;
      await loadBoards();
    } catch (e) {
      _errorMessage = e.toString();
      notifyListeners();
    }
  }

  Future<void> createSubtask(String cardId, String title) async {
    try {
      await _repo.createSubtask(cardId: cardId, title: title);
      _recordHistory(cardId, 'Added subtask "$title"');
      await loadBoards();
    } catch (e) {
      _errorMessage = e.toString();
      notifyListeners();
    }
  }

  Future<void> toggleSubtask(Subtask subtask) async {
    try {
      await _repo.updateSubtask(
        subtask.copyWith(completed: !subtask.completed),
      );
      await loadBoards();
    } catch (e) {
      _errorMessage = e.toString();
      notifyListeners();
    }
  }

  Future<void> deleteSubtask(String subtaskId) async {
    try {
      await _repo.deleteSubtask(subtaskId);
      await loadBoards();
    } catch (e) {
      _errorMessage = e.toString();
      notifyListeners();
    }
  }

  Future<String> enableShareLink(String boardId) async {
    if (_repo is RestBoardRepository) {
      final token = await (_repo as RestBoardRepository).enableShareLink(boardId);
      await loadBoards();
      return token;
    }
    return 'demo-public-token';
  }

  Future<void> revokeShareLink(String boardId) async {
    if (_repo is RestBoardRepository) {
      await (_repo as RestBoardRepository).revokeShareLink(boardId);
      await loadBoards();
    }
  }

  Future<List<BoardMember>> getBoardMembers(String boardId) async {
    if (_repo is RestBoardRepository) {
      return (_repo as RestBoardRepository).getBoardMembers(boardId);
    }
    return const [];
  }

  Future<void> addBoardMember(
      String boardId, String email, String role) async {
    if (_repo is RestBoardRepository) {
      await (_repo as RestBoardRepository).addBoardMember(boardId, email, role);
    }
  }

  Future<void> updateProfile({
    required String name,
    required String avatarUrl,
  }) async {
    if (_repo is RestBoardRepository) {
      final updated = await (_repo as RestBoardRepository).updateProfile(
        name: name,
        avatarUrl: avatarUrl,
      );
      _currentUser = updated;
      try {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString(_kUserNameKey, updated.name);
      } catch (_) {}
      notifyListeners();
      await loadBoards();
    }
  }

  Future<void> updateSubtaskAssignees(
    Subtask subtask,
    List<AuthUser> assignees,
  ) async {
    try {
      await _repo.updateSubtask(subtask.copyWith(assignees: assignees));
      await loadBoards();
    } catch (e) {
      _errorMessage = e.toString();
      notifyListeners();
    }
  }

  Future<void> updateBoardMemberRole(
    String boardId,
    String userId,
    String role,
  ) async {
    if (_repo is RestBoardRepository) {
      await (_repo as RestBoardRepository)
          .updateBoardMemberRole(boardId, userId, role);
      await loadBoards();
    }
  }

  Future<void> removeBoardMember(String boardId, String userId) async {
    if (_repo is RestBoardRepository) {
      await (_repo as RestBoardRepository).removeBoardMember(boardId, userId);
    }
  }
}
