import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/auth_user.dart';
import '../models/board.dart';
import '../models/board_column.dart';
import '../models/card_item.dart';
import '../models/sprint.dart';
import '../state/board_controller.dart';
import '../theme/app_theme.dart';
import '../utils/desktop_window.dart';
import 'widgets/card_detail_dialog.dart';
import 'widgets/desktop_window_shell.dart';
import 'widgets/kanban_column_widget.dart';
import 'widgets/new_board_dialog.dart';
import 'widgets/profile_dialog.dart';
import 'widgets/share_board_dialog.dart';
import 'widgets/task_inspector_panel.dart';
import 'widgets/user_avatar.dart';

class BoardScreen extends StatefulWidget {
  const BoardScreen({super.key, required this.controller});

  final BoardController controller;

  @override
  State<BoardScreen> createState() => _BoardScreenState();
}

class _BoardScreenState extends State<BoardScreen> {
  bool _labelsExpanded = true;

  Future<String?> _promptText(
    BuildContext context, {
    required String title,
    required String label,
    String initial = '',
  }) async {
    final result = await showDialog<String>(
      context: context,
      builder: (_) => _TextPromptDialog(
        title: title,
        label: label,
        initial: initial,
      ),
    );
    if (result == null || result.isEmpty) return null;
    return result;
  }

  Future<void> _openCommandPalette() async {
    final ctrl = widget.controller;
    await showDialog<void>(
      context: context,
      builder: (_) => _CommandPaletteDialog(controller: ctrl),
    );
  }

  Future<void> _handleCreateBoard() async {
    final res = await showNewBoardDialog(context);
    if (res != null) {
      await widget.controller.createBoard(
        title: res.title,
        description: res.description,
        icon: res.icon,
      );
    }
  }

  Future<void> _handleAddColumn(Board board) async {
    final title = await _promptText(
      context,
      title: 'New Lane',
      label: 'Lane name',
    );
    if (title != null) {
      await widget.controller.createColumn(boardId: board.id, title: title);
    }
  }

  Future<void> _handleRenameColumn(BoardColumn column) async {
    final title = await _promptText(
      context,
      title: 'Rename Lane',
      label: 'Lane name',
      initial: column.title,
    );
    if (title != null) {
      await widget.controller.renameColumn(column, title);
    }
  }

  Future<void> _handleCreateSprint(Board board) async {
    final name = await _promptText(
      context,
      title: 'New Sprint',
      label: 'Sprint name (e.g. Sprint 2)',
    );
    if (name != null) {
      await widget.controller.createSprint(boardId: board.id, name: name);
    }
  }

  Future<void> _handleAddCard(BoardColumn column) async {
    final ctrl = widget.controller;
    final defaultSprint =
        ctrl.sprintFilter != null && ctrl.sprintFilter != 'backlog'
            ? ctrl.sprintFilter
            : null;
    final res = await showCardDetailDialog(
      context,
      sprints: ctrl.activeBoard?.sprints ?? const [],
      defaultSprintId: defaultSprint,
    );
    if (res == null || res.deleted) return;
    await ctrl.createCard(
      columnId: column.id,
      title: res.title,
      sprintId: res.sprintId,
      itemType: res.itemType,
      description: res.description,
      priority: res.priority,
      storyPoints: res.storyPoints,
      labels: res.labels,
    );
  }

  Future<void> _handleCardTap(CardItem card, bool isWide) async {
    if (isWide) {
      widget.controller.selectCard(card);
      return;
    }
    final ctrl = widget.controller;
    final board = ctrl.activeBoard;
    if (board == null) return;
    ctrl.selectCard(card);

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF3E3563),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
      ),
      builder: (sheetCtx) {
        return FractionallySizedBox(
          heightFactor: 0.9,
          child: AnimatedBuilder(
            animation: ctrl,
            builder: (_, _) {
              final liveCard = ctrl.selectedCard ?? card;
              return TaskInspectorPanel(
                board: board,
                card: liveCard,
                columns: board.columns,
                sprints: board.sprints,
                history: ctrl.historyFor(liveCard.id),
                onSave: ctrl.updateCard,
                onDelete: () {
                  Navigator.of(sheetCtx).pop();
                  ctrl.deleteCard(liveCard.id);
                },
                onClose: () => Navigator.of(sheetCtx).pop(),
                onAddSubtask: (title) => ctrl.createSubtask(liveCard.id, title),
                onToggleSubtask: ctrl.toggleSubtask,
                onUpdateSubtaskAssignees: ctrl.updateSubtaskAssignees,
                onDeleteSubtask: ctrl.deleteSubtask,
              );
            },
          ),
        );
      },
    );
  }

  Future<void> _handleAddLabel(Board board) async {
    final name = await _promptText(
      context,
      title: 'New Label',
      label: 'Label name',
    );
    if (name != null) {
      widget.controller.addLabel(board.id, name);
    }
  }

  Future<void> _handleRenameLabel(Board board, String oldName) async {
    final name = await _promptText(
      context,
      title: 'Rename Label',
      label: 'Label name',
      initial: oldName,
    );
    if (name != null) {
      await widget.controller.renameLabel(board.id, oldName, name);
    }
  }

  Widget _buildArcSidebar(BuildContext context, {bool inDrawer = false}) {
    final ctrl = widget.controller;
    final active = ctrl.activeBoard;
    final labels = ctrl.labelsForBoard(active);

    return Material(
      color: Colors.transparent,
      child: SizedBox(
        width: 230,
        child: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (isMacDesktop && !inDrawer) const SizedBox(height: 26),
              // Translucent Search bar (Arc style)
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 14, 12, 12),
                child: InkWell(
                  onTap: _openCommandPalette,
                  borderRadius: BorderRadius.circular(10),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.22),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.12),
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.search,
                          size: 16,
                          color: Colors.white.withValues(alpha: 0.7),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          'Search',
                          style: TextStyle(
                            fontSize: 13,
                            color: Colors.white.withValues(alpha: 0.7),
                          ),
                        ),
                        const Spacer(),
                        Text(
                          '⌘K',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: Colors.white.withValues(alpha: 0.55),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              // Primary nav items
              _ArcNavItem(
                icon: Icons.grid_view_rounded,
                label: 'Overview',
                selected: ctrl.section == SidebarSection.overview,
                onTap: () {
                  ctrl.setSection(SidebarSection.overview);
                  if (inDrawer) Navigator.of(context).pop();
                },
              ),
              _ArcNavItem(
                icon: Icons.view_week_outlined,
                label: 'Board',
                selected: ctrl.section == SidebarSection.workItems &&
                    ctrl.labelFilter == null,
                onTap: () {
                  ctrl.setLabelFilter(null);
                  ctrl.setSection(SidebarSection.workItems);
                  if (inDrawer) Navigator.of(context).pop();
                },
              ),
              _ArcNavItem(
                icon: Icons.layers_outlined,
                label: 'Home',
                selected: ctrl.section == SidebarSection.home,
                onTap: () {
                  ctrl.setSection(SidebarSection.home);
                  if (inDrawer) Navigator.of(context).pop();
                },
              ),
              _ArcNavItem(
                icon: Icons.directions_run_rounded,
                label: 'Sprints',
                selected: ctrl.section == SidebarSection.sprints,
                onTap: () {
                  ctrl.setSection(SidebarSection.sprints);
                  if (inDrawer) Navigator.of(context).pop();
                },
              ),
              const SizedBox(height: 10),
              // Expandable Labels list in sidebar with + and per-label edit/delete
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 0, 10, 0),
                child: Row(
                  children: [
                    InkWell(
                      onTap: () =>
                          setState(() => _labelsExpanded = !_labelsExpanded),
                      child: Row(
                        children: [
                          Text(
                            'Labels',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: Colors.white.withValues(alpha: 0.65),
                            ),
                          ),
                          const SizedBox(width: 4),
                          Icon(
                            _labelsExpanded
                                ? Icons.keyboard_arrow_down
                                : Icons.keyboard_arrow_right,
                            size: 15,
                            color: Colors.white.withValues(alpha: 0.55),
                          ),
                        ],
                      ),
                    ),
                    const Spacer(),
                    if (active != null)
                      InkWell(
                        onTap: () => _handleAddLabel(active),
                        borderRadius: BorderRadius.circular(4),
                        child: Padding(
                          padding: const EdgeInsets.all(2),
                          child: Icon(
                            Icons.add,
                            size: 15,
                            color: Colors.white.withValues(alpha: 0.75),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 6),
              Expanded(
                child: _labelsExpanded
                    ? ListView(
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        children: labels.map((label) {
                          final color = AppTheme.labelColor(label);
                          final isSelected = ctrl.labelFilter == label;
                          return InkWell(
                            onTap: () {
                              ctrl.setLabelFilter(isSelected ? null : label);
                              ctrl.setSection(SidebarSection.workItems);
                              if (inDrawer) Navigator.of(context).pop();
                            },
                            borderRadius: BorderRadius.circular(8),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 5,
                              ),
                              decoration: BoxDecoration(
                                color: isSelected
                                    ? Colors.white.withValues(alpha: 0.16)
                                    : Colors.transparent,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Row(
                                children: [
                                  Container(
                                    width: 7,
                                    height: 7,
                                    decoration: BoxDecoration(
                                      color: color,
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                                  const SizedBox(width: 9),
                                  Expanded(
                                    child: Text(
                                      label,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 12.5,
                                        color:
                                            Colors.white.withValues(alpha: 0.88),
                                      ),
                                    ),
                                  ),
                                  if (active != null) ...[
                                    InkWell(
                                      onTap: () =>
                                          _handleRenameLabel(active, label),
                                      borderRadius: BorderRadius.circular(4),
                                      child: Padding(
                                        padding: const EdgeInsets.all(3),
                                        child: Icon(
                                          Icons.edit_outlined,
                                          size: 13,
                                          color: Colors.white
                                              .withValues(alpha: 0.6),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 2),
                                    InkWell(
                                      onTap: () =>
                                          ctrl.deleteLabel(active.id, label),
                                      borderRadius: BorderRadius.circular(4),
                                      child: Padding(
                                        padding: const EdgeInsets.all(3),
                                        child: Icon(
                                          Icons.delete_outline,
                                          size: 13,
                                          color: Colors.white
                                              .withValues(alpha: 0.6),
                                        ),
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          );
                        }).toList(),
                      )
                    : const SizedBox.shrink(),
              ),
              // Bottom Arc-style project emoji switcher + User/Profile/Logout row
              Padding(
                padding: const EdgeInsets.fromLTRB(10, 6, 10, 6),
                child: Row(
                  children: [
                    Expanded(
                      child: InkWell(
                        onTap: () => showProfileDialog(context, ctrl),
                        borderRadius: BorderRadius.circular(8),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 4, vertical: 3),
                          child: Row(
                            children: [
                              UserAvatar(
                                name: ctrl.currentUser?.name ?? 'User',
                                avatarUrl: ctrl.currentUser?.avatarUrl ?? '',
                                size: 22,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  ctrl.currentUser?.name ?? 'User',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: Colors.white.withValues(alpha: 0.9),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Sign out',
                      visualDensity: VisualDensity.compact,
                      onPressed: ctrl.logout,
                      icon: Icon(
                        Icons.logout_rounded,
                        size: 16,
                        color: Colors.white.withValues(alpha: 0.75),
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(10, 0, 10, 12),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.12),
                    ),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: Row(
                            children: ctrl.boards.map((board) {
                              final selected = board.id == active?.id;
                              return Tooltip(
                                message: board.title,
                                child: InkWell(
                                  onTap: () {
                                    ctrl.selectBoard(board.id);
                                    if (inDrawer) Navigator.of(context).pop();
                                  },
                                  borderRadius: BorderRadius.circular(8),
                                  child: AnimatedContainer(
                                    duration: const Duration(milliseconds: 140),
                                    margin: const EdgeInsets.only(right: 4),
                                    padding: const EdgeInsets.all(6),
                                    decoration: BoxDecoration(
                                      color: selected
                                          ? Colors.white.withValues(alpha: 0.22)
                                          : Colors.transparent,
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: Text(
                                      board.icon,
                                      style: const TextStyle(fontSize: 16),
                                    ),
                                  ),
                                ),
                              );
                            }).toList(),
                          ),
                        ),
                      ),
                      Tooltip(
                        message: 'New Project',
                        child: InkWell(
                          onTap: _handleCreateBoard,
                          borderRadius: BorderRadius.circular(8),
                          child: Padding(
                            padding: const EdgeInsets.all(6),
                            child: Icon(
                              Icons.add,
                              size: 18,
                              color: Colors.white.withValues(alpha: 0.8),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMainContent(
    BuildContext context,
    Board? board,
    double columnWidth,
    bool isWide,
  ) {
    final ctrl = widget.controller;

    if (ctrl.isLoading && board == null) {
      return const Center(child: CircularProgressIndicator());
    }

    if (ctrl.section == SidebarSection.home) {
      return _HomeSummaryView(
        boards: ctrl.boards,
        onSelectBoard: (b) {
          ctrl.selectBoard(b.id);
          ctrl.setSection(SidebarSection.workItems);
        },
        onCreateBoard: _handleCreateBoard,
        onSelectCard: (b, card) {
          ctrl.selectBoard(b.id);
          ctrl.selectCard(card);
        },
      );
    }

    if (board == null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.folder_open_rounded,
                size: 48,
                color: Color(0xFF9CA3AF),
              ),
              const SizedBox(height: 12),
              const Text(
                'No projects yet',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF111827),
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'You need to create a project first before using Boards or Sprints. Click the + button to create one.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 13.5, color: Color(0xFF6B7280)),
              ),
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: _handleCreateBoard,
                icon: const Icon(Icons.add),
                label: const Text('Create your first project'),
              ),
            ],
          ),
        ),
      );
    }

    if (ctrl.section == SidebarSection.overview) {
      return _OverviewView(board: board);
    }

    if (ctrl.section == SidebarSection.sprints) {
      return _SprintsView(
        board: board,
        onCreateSprint: () => _handleCreateSprint(board),
        onOpenSprintBoard: (sprint) {
          ctrl.setSprintFilter(sprint.id);
          ctrl.setSection(SidebarSection.workItems);
        },
        onUpdateSprintStatus: (sprint, status) {
          ctrl.updateSprint(sprint.copyWith(status: status));
        },
        onDeleteSprint: ctrl.deleteSprint,
        onAssignToSprint: (card, sprintId) {
          ctrl.assignCardToSprint(card, sprintId);
        },
      );
    }

    if (ctrl.viewMode == BoardViewMode.list) {
      return _ListView(
        board: board,
        filterCards: ctrl.filterCards,
        onCardTap: (card) => _handleCardTap(card, isWide),
      );
    }

    return ListView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
      children: [
        ...board.columns.asMap().entries.map((entry) {
          final col = entry.value;
          final filtered = ctrl.filterCards(col.cards);
          return KanbanColumnWidget(
            column: col,
            columnIndex: entry.key,
            cards: filtered,
            selectedCardId: ctrl.selectedCard?.id,
            width: columnWidth,
            onAddCard: () => _handleAddCard(col),
            onCardTap: (card) => _handleCardTap(card, isWide),
            onCardDropped: (card, targetPos) {
              ctrl.moveCard(
                card: card,
                targetColumnId: col.id,
                targetPosition: targetPos,
              );
            },
            onRenameColumn: () => _handleRenameColumn(col),
            onDeleteColumn: () => ctrl.deleteColumn(col.id),
          );
        }),
        SizedBox(
          width: 48,
          child: Align(
            alignment: Alignment.topCenter,
            child: IconButton.outlined(
              tooltip: 'Add lane',
              onPressed: () => _handleAddColumn(board),
              icon: const Icon(Icons.add, size: 18),
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final ctrl = widget.controller;

    return AnimatedBuilder(
      animation: ctrl,
      builder: (context, _) {
        final width = MediaQuery.sizeOf(context).width;
        final isWide = width >= 900;
        final board = ctrl.activeBoard;
        final selectedCard = ctrl.selectedCard;
        final sidebarWidth = isWide && !ctrl.sidebarCollapsed ? 230.0 : 0.0;
        final inspectorWidth =
            isWide && selectedCard != null && board != null ? 340.0 : 0.0;
        final availableBoardWidth =
            (width - sidebarWidth - inspectorWidth - 80).clamp(280.0, 2000.0);
        final columnCount =
            (board?.columns.length ?? 4).clamp(1, 5);
        final columnWidth = width < 600
            ? (width * 0.82).clamp(250.0, 320.0)
            : (availableBoardWidth / columnCount).clamp(256.0, 320.0);
        final totalItems = board?.totalCards ?? 0;

        return CallbackShortcuts(
          bindings: {
            const SingleActivator(LogicalKeyboardKey.keyK, meta: true):
                _openCommandPalette,
            const SingleActivator(LogicalKeyboardKey.keyK, control: true):
                _openCommandPalette,
          },
          child: Focus(
            autofocus: true,
            child: DesktopWindowShell(
              darkControls: false,
              child: Scaffold(
              bottomNavigationBar: isWide
                  ? null
                  : NavigationBar(
                      selectedIndex: switch (ctrl.section) {
                        SidebarSection.home => 0,
                        SidebarSection.workItems => 1,
                        SidebarSection.sprints => 2,
                        SidebarSection.overview => 3,
                      },
                      onDestinationSelected: (idx) {
                        switch (idx) {
                          case 0:
                            ctrl.setSection(SidebarSection.home);
                          case 1:
                            ctrl.setSection(SidebarSection.workItems);
                          case 2:
                            ctrl.setSection(SidebarSection.sprints);
                          case 3:
                            ctrl.setSection(SidebarSection.overview);
                        }
                      },
                      destinations: const [
                        NavigationDestination(
                          icon: Icon(Icons.layers_outlined),
                          label: 'Home',
                        ),
                        NavigationDestination(
                          icon: Icon(Icons.view_week_outlined),
                          label: 'Board',
                        ),
                        NavigationDestination(
                          icon: Icon(Icons.directions_run_rounded),
                          label: 'Sprints',
                        ),
                        NavigationDestination(
                          icon: Icon(Icons.grid_view_rounded),
                          label: 'Overview',
                        ),
                      ],
                    ),
              drawer: isWide
                  ? null
                  : Drawer(
                      backgroundColor: const Color(0xFF3E3563),
                      child: _buildArcSidebar(context, inDrawer: true),
                    ),
              body: Container(
                // Arc-style deep slate-to-purple gradient background
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      Color(0xFF282D4F),
                      Color(0xFF473B6B),
                      Color(0xFF6B478C),
                    ],
                  ),
                ),
                child: Row(
                  children: [
                    if (isWide && !ctrl.sidebarCollapsed)
                      _buildArcSidebar(context),
                    // Framed White Kanban Sheet
                    Expanded(
                      child: Padding(
                        padding: isWide
                            ? const EdgeInsets.fromLTRB(2, 10, 10, 10)
                            : EdgeInsets.zero,
                        child: Container(
                          decoration: BoxDecoration(
                            color: const Color(0xFFFAFAFC),
                            borderRadius: isWide
                                ? BorderRadius.circular(14)
                                : BorderRadius.zero,
                            boxShadow: isWide
                                ? [
                                    BoxShadow(
                                      color:
                                          Colors.black.withValues(alpha: 0.22),
                                      blurRadius: 24,
                                      offset: const Offset(0, 8),
                                    ),
                                  ]
                                : null,
                          ),
                          clipBehavior: Clip.antiAlias,
                          child: Column(
                            children: [
                              // Breadcrumb row: [Icon] Project > Board
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 8,
                                ),
                                decoration: const BoxDecoration(
                                  color: Colors.white,
                                  border: Border(
                                    bottom: BorderSide(color: Color(0xFFEAECEF)),
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    if (!isWide)
                                      Builder(
                                        builder: (ctx) => IconButton(
                                          icon: const Icon(Icons.menu,
                                              color: Color(0xFF374151)),
                                          onPressed: () =>
                                              Scaffold.of(ctx).openDrawer(),
                                        ),
                                      ),
                                    if (board != null) ...[
                                      Text(board.icon,
                                          style: const TextStyle(fontSize: 16)),
                                      const SizedBox(width: 8),
                                      Flexible(
                                        child: Text(
                                          ctrl.section == SidebarSection.home
                                              ? 'Home'
                                              : board.title,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            fontSize: 13.5,
                                            fontWeight: FontWeight.w700,
                                            color: Color(0xFF111827),
                                          ),
                                        ),
                                      ),
                                      if (ctrl.section !=
                                          SidebarSection.home) ...[
                                        const Padding(
                                          padding: EdgeInsets.symmetric(
                                              horizontal: 6),
                                          child: Icon(
                                            Icons.chevron_right,
                                            size: 16,
                                            color: Color(0xFF9CA3AF),
                                          ),
                                        ),
                                        Text(
                                          ctrl.section ==
                                                  SidebarSection.overview
                                              ? 'Overview'
                                              : (ctrl.section ==
                                                      SidebarSection.sprints
                                                  ? 'Sprints'
                                                  : 'Board'),
                                          style: const TextStyle(
                                            fontSize: 13,
                                            color: Color(0xFF6B7280),
                                          ),
                                        ),
                                        if (ctrl.section ==
                                                SidebarSection.workItems &&
                                            ctrl.sprintFilter != null) ...[
                                          const SizedBox(width: 8),
                                          InputChip(
                                            label: Text(
                                              board.sprints
                                                      .where((s) =>
                                                          s.id ==
                                                          ctrl.sprintFilter)
                                                      .map((s) => s.name)
                                                      .firstOrNull ??
                                                  'Sprint',
                                              style: const TextStyle(
                                                  fontSize: 11.5),
                                            ),
                                            visualDensity:
                                                VisualDensity.compact,
                                            onDeleted: () =>
                                                ctrl.setSprintFilter(null),
                                          ),
                                        ],
                                      ],
                                    ],
                                    const Spacer(),
                                    if (board != null)
                                      TextButton.icon(
                                        onPressed: () => showShareBoardDialog(
                                            context, ctrl, board),
                                        icon: const Icon(
                                          Icons.share_outlined,
                                          size: 16,
                                          color: Color(0xFF4F46E5),
                                        ),
                                        label: const Text(
                                          'Share',
                                          style: TextStyle(
                                            fontSize: 12.5,
                                            fontWeight: FontWeight.w600,
                                            color: Color(0xFF4F46E5),
                                          ),
                                        ),
                                      ),
                                    if (!isWide)
                                      IconButton(
                                        tooltip: 'Search',
                                        onPressed: _openCommandPalette,
                                        icon: const Icon(Icons.search,
                                            color: Color(0xFF374151)),
                                      ),
                                  ],
                                ),
                              ),
                              // Toolbar row: Board 48 | [Kanban] [List] [Add work item]
                              if (ctrl.section == SidebarSection.workItems &&
                                  board != null)
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 16,
                                    vertical: 10,
                                  ),
                                  color: const Color(0xFFFAFAFC),
                                  child: Row(
                                    children: [
                                      const Icon(
                                        Icons.view_week_outlined,
                                        size: 18,
                                        color: Color(0xFF4B5563),
                                      ),
                                      const SizedBox(width: 8),
                                      const Text(
                                        'Board',
                                        style: TextStyle(
                                          fontSize: 14.5,
                                          fontWeight: FontWeight.w700,
                                          color: Color(0xFF111827),
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Text(
                                        '$totalItems • ${board.totalStoryPoints} pts',
                                        style: const TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w600,
                                          color: Color(0xFF9CA3AF),
                                        ),
                                      ),
                                      if (ctrl.labelFilter != null) ...[
                                        const SizedBox(width: 10),
                                        InputChip(
                                          label: Text(ctrl.labelFilter!),
                                          onDeleted: () =>
                                              ctrl.setLabelFilter(null),
                                        ),
                                      ],
                                      const Spacer(),
                                      if (isWide) ...[
                                        _ToolbarPill(
                                          icon: Icons.view_kanban_outlined,
                                          label: 'Kanban',
                                          selected: ctrl.viewMode ==
                                              BoardViewMode.kanban,
                                          onTap: () => ctrl
                                              .setViewMode(BoardViewMode.kanban),
                                        ),
                                        const SizedBox(width: 6),
                                        _ToolbarPill(
                                          icon: Icons.format_list_bulleted,
                                          label: 'List',
                                          selected: ctrl.viewMode ==
                                              BoardViewMode.list,
                                          onTap: () => ctrl
                                              .setViewMode(BoardViewMode.list),
                                        ),
                                        const SizedBox(width: 10),
                                      ],
                                      if (board.columns.isNotEmpty)
                                        OutlinedButton(
                                          onPressed: () => _handleAddCard(
                                              board.columns.first),
                                          style: OutlinedButton.styleFrom(
                                            foregroundColor:
                                                const Color(0xFF111827),
                                            backgroundColor: Colors.white,
                                            side: const BorderSide(
                                                color: Color(0xFFD1D5DB)),
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 12,
                                              vertical: 8,
                                            ),
                                          ),
                                          child: const Text(
                                            'Add work item',
                                            style: TextStyle(
                                              fontSize: 12.5,
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                        ),
                                    ],
                                  ),
                                ),
                              if (ctrl.errorMessage != null)
                                MaterialBanner(
                                  content: Text(ctrl.errorMessage!),
                                  actions: [
                                    TextButton(
                                      onPressed: ctrl.clearError,
                                      child: const Text('Dismiss'),
                                    ),
                                  ],
                                ),
                              Expanded(
                                child: _buildMainContent(
                                  context,
                                  board,
                                  columnWidth,
                                  isWide,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    if (isWide && selectedCard != null && board != null)
                      TaskInspectorPanel(
                        board: board,
                        card: selectedCard,
                        columns: board.columns,
                        sprints: board.sprints,
                        history: ctrl.historyFor(selectedCard.id),
                        onSave: ctrl.updateCard,
                        onDelete: () => ctrl.deleteCard(selectedCard.id),
                        onClose: () => ctrl.selectCard(null),
                        onAddSubtask: (title) =>
                            ctrl.createSubtask(selectedCard.id, title),
                        onToggleSubtask: ctrl.toggleSubtask,
                        onUpdateSubtaskAssignees: ctrl.updateSubtaskAssignees,
                        onDeleteSubtask: ctrl.deleteSubtask,
                      ),
                  ],
                ),
              ),
            ),
            ),
          ),
        );
      },
    );
  }
}

class _ProjectGrid extends StatelessWidget {
  const _ProjectGrid({
    required this.boards,
    required this.wide,
    required this.onSelectBoard,
  });

  final List<Board> boards;
  final bool wide;
  final ValueChanged<Board> onSelectBoard;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 12,
      runSpacing: 12,
      children: boards.map((b) {
        final count = b.totalCards;
        final done = b.columns
            .where((c) =>
                c.title.toLowerCase().contains('done') ||
                c.title.toLowerCase().contains('complete'))
            .fold<int>(0, (s, c) => s + c.cards.length);
        final pct = count == 0 ? 0.0 : done / count;
        final memberUsers = b.members
            .map((m) => AuthUser(
                  id: m.userId,
                  name: m.name,
                  email: m.email,
                  avatarUrl: m.avatarUrl,
                ))
            .toList();

        return SizedBox(
          width: wide ? 260 : double.infinity,
          child: InkWell(
            onTap: () => onSelectBoard(b),
            borderRadius: BorderRadius.circular(12),
            child: Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFFE5E7EB)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(b.icon, style: const TextStyle(fontSize: 20)),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          b.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF111827),
                          ),
                        ),
                      ),
                      if (b.isSharedWithMe)
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: const Color(0xFFEEF2FF),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            b.role,
                            style: const TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w600,
                              color: Color(0xFF4F46E5),
                            ),
                          ),
                        )
                      else
                        Text(
                          '$count',
                          style: const TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF9CA3AF),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    b.description.isEmpty ? 'No description' : b.description,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12,
                      color: Color(0xFF6B7280),
                    ),
                  ),
                  const SizedBox(height: 12),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(
                      value: pct,
                      minHeight: 6,
                      backgroundColor: const Color(0xFFF3F4F6),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Text(
                        '$done of $count done',
                        style: const TextStyle(
                          fontSize: 11.5,
                          color: Color(0xFF6B7280),
                        ),
                      ),
                      const Spacer(),
                      if (memberUsers.isNotEmpty)
                        AvatarStack(users: memberUsers, size: 20),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      }).toList(),
    );
  }
}

class _ArcNavItem extends StatelessWidget {
  const _ArcNavItem({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          decoration: BoxDecoration(
            color: selected
                ? Colors.white.withValues(alpha: 0.16)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Row(
            children: [
              Icon(
                icon,
                size: 17,
                color: Colors.white.withValues(alpha: selected ? 1.0 : 0.72),
              ),
              const SizedBox(width: 10),
              Text(
                label,
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                  color: Colors.white.withValues(alpha: selected ? 1.0 : 0.78),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ToolbarPill extends StatelessWidget {
  const _ToolbarPill({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: selected ? Colors.white : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: selected ? const Color(0xFFD1D5DB) : Colors.transparent,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 15,
              color: selected
                  ? const Color(0xFF111827)
                  : const Color(0xFF6B7280),
            ),
            const SizedBox(width: 5),
            Text(
              label,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: selected
                    ? const Color(0xFF111827)
                    : const Color(0xFF6B7280),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ListView extends StatelessWidget {
  const _ListView({
    required this.board,
    required this.filterCards,
    required this.onCardTap,
  });

  final Board board;
  final List<CardItem> Function(List<CardItem>) filterCards;
  final ValueChanged<CardItem> onCardTap;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: board.columns.map((col) {
        final cards = filterCards(col.cards);
        return Padding(
          padding: const EdgeInsets.only(bottom: 18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${col.title} (${cards.length})',
                style: const TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF111827),
                ),
              ),
              const SizedBox(height: 8),
              ...cards.asMap().entries.map((entry) {
                final card = entry.value;
                return Card(
                  color: Colors.white,
                  margin: const EdgeInsets.only(bottom: 6),
                  child: ListTile(
                    dense: true,
                    onTap: () => onCardTap(card),
                    leading: Text(
                      card.displayKey(entry.key),
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF3B82F6),
                      ),
                    ),
                    title: Text(
                      card.title,
                      style: const TextStyle(color: Color(0xFF111827)),
                    ),
                    trailing: Text(
                      card.priority.label,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppTheme.priorityColor(card.priority),
                      ),
                    ),
                  ),
                );
              }),
            ],
          ),
        );
      }).toList(),
    );
  }
}

class _OverviewView extends StatelessWidget {
  const _OverviewView({required this.board});

  final Board board;

  @override
  Widget build(BuildContext context) {
    final total = board.totalCards;
    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        Text(
          '${board.icon} ${board.title} — Overview',
          style: const TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.w800,
            color: Color(0xFF111827),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          board.description.isEmpty ? 'No description' : board.description,
          style: const TextStyle(fontSize: 14, color: Color(0xFF6B7280)),
        ),
        const SizedBox(height: 20),
        Wrap(
          spacing: 12,
          runSpacing: 12,
          children: board.columns.map((col) {
            final pct = total == 0 ? 0.0 : col.cards.length / total;
            return SizedBox(
              width: 220,
              child: Card(
                color: Colors.white,
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        col.title,
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF111827),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        '${col.cards.length} items',
                        style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF111827),
                        ),
                      ),
                      const SizedBox(height: 8),
                      LinearProgressIndicator(value: pct),
                    ],
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }
}

class _SprintsView extends StatelessWidget {
  const _SprintsView({
    required this.board,
    required this.onCreateSprint,
    required this.onOpenSprintBoard,
    required this.onUpdateSprintStatus,
    required this.onDeleteSprint,
    required this.onAssignToSprint,
  });

  final Board board;
  final VoidCallback onCreateSprint;
  final ValueChanged<Sprint> onOpenSprintBoard;
  final void Function(Sprint sprint, SprintStatus status) onUpdateSprintStatus;
  final ValueChanged<String> onDeleteSprint;
  final void Function(CardItem card, String sprintId) onAssignToSprint;

  Color _statusColor(SprintStatus status) {
    return switch (status) {
      SprintStatus.planned => const Color(0xFF6B7280),
      SprintStatus.active => const Color(0xFF16A34A),
      SprintStatus.completed => const Color(0xFF6366F1),
    };
  }

  @override
  Widget build(BuildContext context) {
    final backlogItems = <({String colTitle, CardItem card})>[];
    final allCards = <CardItem>[];

    for (final col in board.columns) {
      for (final card in col.cards) {
        allCards.add(card);
        if (card.sprintId == null) {
          backlogItems.add((colTitle: col.title, card: card));
        }
      }
    }

    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${board.icon} ${board.title} — Sprints',
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF111827),
                    ),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Create sprints for dedicated sprint boards and pull tasks from your backlog.',
                    style: TextStyle(fontSize: 13.5, color: Color(0xFF6B7280)),
                  ),
                ],
              ),
            ),
            FilledButton.icon(
              onPressed: onCreateSprint,
              icon: const Icon(Icons.add, size: 18),
              label: const Text('New Sprint'),
            ),
          ],
        ),
        const SizedBox(height: 20),
        if (board.sprints.isEmpty)
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFFE5E7EB)),
            ),
            child: const Text(
              'No sprints yet. Click "New Sprint" to create your first sprint.',
              style: TextStyle(color: Color(0xFF6B7280)),
            ),
          )
        else
          ...board.sprints.map((sprint) {
            final sprintCards =
                allCards.where((c) => c.sprintId == sprint.id).toList();
            final points = sprintCards.fold<int>(
                0, (sum, c) => sum + (c.storyPoints ?? 0));
            final color = _statusColor(sprint.status);

            return Container(
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFFE5E7EB)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.directions_run_rounded, size: 18, color: color),
                      const SizedBox(width: 8),
                      Text(
                        sprint.name,
                        style: const TextStyle(
                          fontSize: 15.5,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF111827),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 2),
                        decoration: BoxDecoration(
                          color: color.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          sprint.status.label,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: color,
                          ),
                        ),
                      ),
                      const Spacer(),
                      Text(
                        '${sprintCards.length} items • $points pts',
                        style: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF6B7280),
                        ),
                      ),
                      const SizedBox(width: 10),
                      FilledButton.tonalIcon(
                        onPressed: () => onOpenSprintBoard(sprint),
                        icon: const Icon(Icons.view_kanban_outlined, size: 16),
                        label: const Text('Open Board'),
                      ),
                      const SizedBox(width: 6),
                      if (sprint.status == SprintStatus.planned)
                        OutlinedButton(
                          onPressed: () =>
                              onUpdateSprintStatus(sprint, SprintStatus.active),
                          child: const Text('Start'),
                        )
                      else if (sprint.status == SprintStatus.active)
                        OutlinedButton(
                          onPressed: () => onUpdateSprintStatus(
                              sprint, SprintStatus.completed),
                          child: const Text('Complete'),
                        ),
                      IconButton(
                        tooltip: 'Delete sprint',
                        onPressed: () => onDeleteSprint(sprint.id),
                        icon: const Icon(Icons.delete_outline, size: 18),
                      ),
                    ],
                  ),
                  if (sprint.goal.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Text(
                      sprint.goal,
                      style: const TextStyle(
                        fontSize: 13,
                        color: Color(0xFF6B7280),
                      ),
                    ),
                  ],
                ],
              ),
            );
          }),
        const SizedBox(height: 24),
        Text(
          'Backlog (${backlogItems.length})',
          style: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w700,
            color: Color(0xFF111827),
          ),
        ),
        const SizedBox(height: 4),
        const Text(
          'Tasks not assigned to a sprint yet. Add them directly to a sprint:',
          style: TextStyle(fontSize: 12.5, color: Color(0xFF6B7280)),
        ),
        const SizedBox(height: 10),
        if (backlogItems.isEmpty)
          const Text(
            'No backlog items left — all tasks are assigned to a sprint!',
            style: TextStyle(fontSize: 13, color: Color(0xFF6B7280)),
          )
        else
          ...backlogItems.map((entry) {
            return Container(
              margin: const EdgeInsets.only(bottom: 8),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: const Color(0xFFE5E7EB)),
              ),
              child: ListTile(
                dense: true,
                title: Text(
                  entry.card.title,
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF111827),
                  ),
                ),
                subtitle: Text(
                  '${entry.card.itemType.label} • ${entry.colTitle}'
                  '${entry.card.storyPoints != null ? ' • ${entry.card.storyPoints} pts' : ''}',
                  style: const TextStyle(fontSize: 12, color: Color(0xFF6B7280)),
                ),
                trailing: board.sprints.isEmpty
                    ? null
                    : PopupMenuButton<String>(
                        tooltip: 'Add to sprint',
                        onSelected: (sprintId) =>
                            onAssignToSprint(entry.card, sprintId),
                        itemBuilder: (_) => board.sprints
                            .map(
                              (s) => PopupMenuItem(
                                value: s.id,
                                child: Text('Add to ${s.name}'),
                              ),
                            )
                            .toList(),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 6),
                          decoration: BoxDecoration(
                            color: const Color(0xFFEEF2FF),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.add, size: 15, color: Color(0xFF4F46E5)),
                              SizedBox(width: 4),
                              Text(
                                'Add to Sprint',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: Color(0xFF4F46E5),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
              ),
            );
          }),
      ],
    );
  }
}

class _HomeSummaryView extends StatelessWidget {
  const _HomeSummaryView({
    required this.boards,
    required this.onSelectBoard,
    required this.onCreateBoard,
    required this.onSelectCard,
  });

  final List<Board> boards;
  final ValueChanged<Board> onSelectBoard;
  final VoidCallback onCreateBoard;
  final void Function(Board board, CardItem card) onSelectCard;

  @override
  Widget build(BuildContext context) {
    var totalItems = 0;
    var doneItems = 0;
    final urgentOrHigh = <({Board board, String colTitle, CardItem card})>[];

    for (final b in boards) {
      for (final col in b.columns) {
        totalItems += col.cards.length;
        final isDone = col.title.toLowerCase().contains('done') ||
            col.title.toLowerCase().contains('complete');
        if (isDone) {
          doneItems += col.cards.length;
        }
        for (final c in col.cards) {
          if (!isDone &&
              (c.priority == CardPriority.urgent ||
                  c.priority == CardPriority.high)) {
            urgentOrHigh.add((board: b, colTitle: col.title, card: c));
          }
        }
      }
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth >= 700;
        final statWidth = wide
            ? ((constraints.maxWidth - 48 - 36) / 4).clamp(150.0, 260.0)
            : ((constraints.maxWidth - 48 - 12) / 2).clamp(130.0, 260.0);

        return ListView(
          padding: const EdgeInsets.all(24),
          children: [
            Row(
              children: [
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Welcome to FlowBoards',
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF111827),
                        ),
                      ),
                      SizedBox(height: 4),
                      Text(
                        'Your projects, progress, and top priorities in one place.',
                        style: TextStyle(fontSize: 13.5, color: Color(0xFF6B7280)),
                      ),
                    ],
                  ),
                ),
                FilledButton.icon(
                  onPressed: onCreateBoard,
                  icon: const Icon(Icons.add, size: 18),
                  label: const Text('New Project'),
                ),
              ],
            ),
            const SizedBox(height: 20),
            // KPI Row
            Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                _HomeStatCard(
                  width: statWidth,
                  label: 'Projects',
                  value: '${boards.length}',
                  icon: Icons.folder_outlined,
                  color: const Color(0xFF6366F1),
                ),
                _HomeStatCard(
                  width: statWidth,
                  label: 'Total Items',
                  value: '$totalItems',
                  icon: Icons.check_box_outlined,
                  color: const Color(0xFF3B82F6),
                ),
                _HomeStatCard(
                  width: statWidth,
                  label: 'High / Urgent',
                  value: '${urgentOrHigh.length}',
                  icon: Icons.priority_high_rounded,
                  color: const Color(0xFFF59E0B),
                ),
                _HomeStatCard(
                  width: statWidth,
                  label: 'Completed',
                  value: '$doneItems',
                  icon: Icons.check_circle_outline,
                  color: const Color(0xFF22C55E),
                ),
              ],
            ),
            const SizedBox(height: 28),
            const Text(
              'My Projects',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: Color(0xFF111827),
              ),
            ),
            const SizedBox(height: 12),
            if (boards.where((b) => !b.isSharedWithMe).isEmpty)
              const Text(
                'No projects yet — click "New Project" or the + icon in the sidebar to create one.',
                style: TextStyle(fontSize: 13, color: Color(0xFF6B7280)),
              )
            else
              _ProjectGrid(
                boards: boards.where((b) => !b.isSharedWithMe).toList(),
                wide: wide,
                onSelectBoard: onSelectBoard,
              ),
            if (boards.any((b) => b.isSharedWithMe)) ...[
              const SizedBox(height: 28),
              const Text(
                'Shared with me',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF111827),
                ),
              ),
              const SizedBox(height: 12),
              _ProjectGrid(
                boards: boards.where((b) => b.isSharedWithMe).toList(),
                wide: wide,
                onSelectBoard: onSelectBoard,
              ),
            ],
            const SizedBox(height: 28),
            const Text(
              'Focus — High & Urgent',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: Color(0xFF111827),
              ),
            ),
            const SizedBox(height: 10),
            if (urgentOrHigh.isEmpty)
              const Text(
                'All caught up! No open high or urgent items.',
                style: TextStyle(fontSize: 13, color: Color(0xFF6B7280)),
              )
            else
              ...urgentOrHigh.map(
                (item) => Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: const Color(0xFFE5E7EB)),
                  ),
                  child: ListTile(
                    dense: true,
                    leading: Text(item.board.icon,
                        style: const TextStyle(fontSize: 18)),
                    title: Text(
                      item.card.title,
                      style: const TextStyle(
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF111827),
                      ),
                    ),
                    subtitle: Text(
                      '${item.board.title} • ${item.colTitle}',
                      style: const TextStyle(
                          fontSize: 12, color: Color(0xFF6B7280)),
                    ),
                    trailing: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: AppTheme.priorityColor(item.card.priority)
                            .withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        item.card.priority.label,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: AppTheme.priorityColor(item.card.priority),
                        ),
                      ),
                    ),
                    onTap: () => onSelectCard(item.board, item.card),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _HomeStatCard extends StatelessWidget {
  const _HomeStatCard({
    required this.width,
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
  });

  final double width;
  final String label;
  final String value;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: const Color(0xFFE5E7EB)),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(icon, size: 18, color: color),
            ),
            const SizedBox(width: 12),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  value,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF111827),
                  ),
                ),
                Text(
                  label,
                  style: const TextStyle(
                    fontSize: 11.5,
                    color: Color(0xFF6B7280),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _TextPromptDialog extends StatefulWidget {
  const _TextPromptDialog({
    required this.title,
    required this.label,
    required this.initial,
  });

  final String title;
  final String label;
  final String initial;

  @override
  State<_TextPromptDialog> createState() => _TextPromptDialogState();
}

class _TextPromptDialogState extends State<_TextPromptDialog> {
  late final TextEditingController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = TextEditingController(text: widget.initial);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.title),
      content: TextField(
        controller: _ctrl,
        autofocus: true,
        decoration: InputDecoration(labelText: widget.label),
        onSubmitted: (v) => Navigator.of(context).pop(v.trim()),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(_ctrl.text.trim()),
          child: const Text('Save'),
        ),
      ],
    );
  }
}

class _CommandPaletteDialog extends StatefulWidget {
  const _CommandPaletteDialog({required this.controller});

  final BoardController controller;

  @override
  State<_CommandPaletteDialog> createState() => _CommandPaletteDialogState();
}

class _CommandPaletteDialogState extends State<_CommandPaletteDialog> {
  late final TextEditingController _search;

  @override
  void initState() {
    super.initState();
    _search = TextEditingController(text: widget.controller.searchQuery);
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ctrl = widget.controller;
    final q = _search.text.trim().toLowerCase();
    final matches = <({Board board, BoardColumn col, CardItem card})>[];
    for (final b in ctrl.boards) {
      for (final col in b.columns) {
        for (final c in col.cards) {
          if (q.isEmpty ||
              c.title.toLowerCase().contains(q) ||
              c.itemKey.toLowerCase().contains(q) ||
              c.labels.any((l) => l.toLowerCase().contains(q))) {
            matches.add((board: b, col: col, card: c));
          }
        }
      }
    }

    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 60),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 520, maxHeight: 420),
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(12),
              child: TextField(
                controller: _search,
                autofocus: true,
                onChanged: (_) => setState(() {}),
                decoration: const InputDecoration(
                  hintText: 'Search work items across all projects...',
                  prefixIcon: Icon(Icons.search),
                ),
              ),
            ),
            const Divider(height: 1),
            Expanded(
              child: ListView.builder(
                itemCount: matches.length,
                itemBuilder: (_, idx) {
                  final item = matches[idx];
                  return ListTile(
                    dense: true,
                    leading: Text(item.board.icon,
                        style: const TextStyle(fontSize: 18)),
                    title: Text(item.card.title),
                    subtitle: Text(
                      '${item.board.title} • ${item.col.title} • ${item.card.displayKey(idx)}',
                    ),
                    onTap: () {
                      Navigator.of(context).pop();
                      ctrl.selectBoard(item.board.id);
                      ctrl.setSection(SidebarSection.workItems);
                      ctrl.selectCard(item.card);
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
