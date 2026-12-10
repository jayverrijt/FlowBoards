import 'package:flutter/material.dart';
import 'package:flutter_markdown_plus/flutter_markdown_plus.dart';

import '../../models/auth_user.dart';
import '../../models/board.dart';
import '../../models/board_column.dart';
import '../../models/card_item.dart';
import '../../models/sprint.dart';
import '../../models/subtask.dart';
import '../../state/board_controller.dart';
import '../../theme/app_theme.dart';
import 'user_avatar.dart';

class TaskInspectorPanel extends StatefulWidget {
  const TaskInspectorPanel({
    super.key,
    required this.board,
    required this.card,
    required this.columns,
    required this.sprints,
    required this.history,
    required this.onSave,
    required this.onDelete,
    required this.onClose,
    required this.onAddSubtask,
    required this.onToggleSubtask,
    required this.onUpdateSubtaskAssignees,
    required this.onDeleteSubtask,
  });

  final Board board;
  final CardItem card;
  final List<BoardColumn> columns;
  final List<Sprint> sprints;
  final List<CardHistoryEntry> history;
  final ValueChanged<CardItem> onSave;
  final VoidCallback onDelete;
  final VoidCallback onClose;
  final ValueChanged<String> onAddSubtask;
  final ValueChanged<Subtask> onToggleSubtask;
  final void Function(Subtask subtask, List<AuthUser> assignees)
      onUpdateSubtaskAssignees;
  final ValueChanged<String> onDeleteSubtask;

  @override
  State<TaskInspectorPanel> createState() => _TaskInspectorPanelState();
}

class _TaskInspectorPanelState extends State<TaskInspectorPanel> {
  int _tabIndex = 0; // 0 = Details, 1 = History
  bool _editingNotes = false;

  late TextEditingController _titleCtrl;
  late TextEditingController _descCtrl;
  late TextEditingController _subtaskCtrl;
  late TextEditingController _newLabelCtrl;
  bool _addingLabel = false;

  static const _pointOptions = [null, 1, 2, 3, 5, 8, 13, 21];

  @override
  void initState() {
    super.initState();
    _subtaskCtrl = TextEditingController();
    _newLabelCtrl = TextEditingController();
    _syncFromCard();
  }

  @override
  void didUpdateWidget(covariant TaskInspectorPanel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.card.id != widget.card.id) {
      _titleCtrl.dispose();
      _descCtrl.dispose();
      _editingNotes = false;
      _addingLabel = false;
      _syncFromCard();
    }
  }

  void _syncFromCard() {
    _titleCtrl = TextEditingController(text: widget.card.title);
    _descCtrl = TextEditingController(text: widget.card.description);
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _descCtrl.dispose();
    _subtaskCtrl.dispose();
    _newLabelCtrl.dispose();
    super.dispose();
  }

  void _commit({
    String? columnId,
    String? sprintId,
    bool clearSprint = false,
    CardType? itemType,
    CardPriority? priority,
    int? storyPoints,
    bool clearStoryPoints = false,
    List<String>? labels,
    List<AuthUser>? assignees,
  }) {
    final title = _titleCtrl.text.trim();
    if (title.isEmpty) return;

    widget.onSave(
      widget.card.copyWith(
        columnId: columnId ?? widget.card.columnId,
        sprintId: sprintId,
        clearSprint: clearSprint,
        itemType: itemType ?? widget.card.itemType,
        title: title,
        description: _descCtrl.text.trim(),
        priority: priority ?? widget.card.priority,
        storyPoints: storyPoints,
        clearStoryPoints: clearStoryPoints,
        labels: labels ?? widget.card.labels,
        assignees: assignees ?? widget.card.assignees,
      ),
    );
  }

  List<AuthUser> get _boardUsers {
    return widget.board.members
        .map((m) => AuthUser(
              id: m.userId,
              name: m.name,
              email: m.email,
              avatarUrl: m.avatarUrl,
            ))
        .toList();
  }

  Future<void> _pickAssignees({
    required List<AuthUser> current,
    required ValueChanged<List<AuthUser>> onChanged,
  }) async {
    final candidates = _boardUsers;
    if (candidates.isEmpty) return;

    final selectedIds = current.map((u) => u.id).toSet();
    await showDialog<void>(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return AlertDialog(
              title: const Text('Assign People'),
              content: SizedBox(
                width: 320,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: candidates.map((u) {
                    final checked = selectedIds.contains(u.id);
                    return CheckboxListTile(
                      value: checked,
                      secondary: UserAvatar(
                        name: u.name,
                        avatarUrl: u.avatarUrl,
                        size: 28,
                      ),
                      title: Text(u.name),
                      subtitle: Text(u.email, style: const TextStyle(fontSize: 11)),
                      onChanged: (v) {
                        setModalState(() {
                          if (v == true) {
                            selectedIds.add(u.id);
                          } else {
                            selectedIds.remove(u.id);
                          }
                        });
                      },
                    );
                  }).toList(),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(ctx).pop(),
                  child: const Text('Cancel'),
                ),
                FilledButton(
                  onPressed: () {
                    Navigator.of(ctx).pop();
                    onChanged(
                      candidates
                          .where((u) => selectedIds.contains(u.id))
                          .toList(),
                    );
                  },
                  child: const Text('Apply'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  void _submitSubtask() {
    final text = _subtaskCtrl.text.trim();
    if (text.isEmpty) return;
    _subtaskCtrl.clear();
    widget.onAddSubtask(text);
  }

  void _submitLabel() {
    final text = _newLabelCtrl.text.trim();
    _newLabelCtrl.clear();
    setState(() => _addingLabel = false);
    if (text.isEmpty || widget.card.labels.contains(text)) return;
    _commit(labels: [...widget.card.labels, text]);
  }

  @override
  Widget build(BuildContext context) {
    final card = widget.card;
    final keyText = card.displayKey(card.position);
    final currentCol = widget.columns
            .where((c) => c.id == card.columnId)
            .firstOrNull ??
        widget.columns.firstOrNull;
    final currentSprint = widget.sprints
        .where((s) => s.id == card.sprintId)
        .firstOrNull;

    return Material(
      color: Colors.transparent,
      child: SizedBox(
        width: 360,
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(4, 10, 12, 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Top segmented Details / History pill + Close
                Row(
                  children: [
                    Expanded(
                      child: Container(
                        padding: const EdgeInsets.all(3),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.25),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Row(
                          children: [
                            _SegmentTab(
                              label: 'Details',
                              selected: _tabIndex == 0,
                              onTap: () => setState(() => _tabIndex = 0),
                            ),
                            _SegmentTab(
                              label: 'History',
                              selected: _tabIndex == 1,
                              onTap: () => setState(() => _tabIndex = 1),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    IconButton(
                      tooltip: 'Delete work item',
                      onPressed: widget.onDelete,
                      icon: Icon(
                        Icons.delete_outline,
                        size: 17,
                        color: Colors.white.withValues(alpha: 0.7),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Close',
                      onPressed: widget.onClose,
                      icon: Icon(
                        Icons.close,
                        size: 18,
                        color: Colors.white.withValues(alpha: 0.75),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                // Breadcrumb: ⚡ Workspace > FLOW-1
                Row(
                  children: [
                    Text(widget.board.icon, style: const TextStyle(fontSize: 13)),
                    const SizedBox(width: 6),
                    Text(
                      widget.board.title,
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: Colors.white.withValues(alpha: 0.85),
                      ),
                    ),
                    Icon(
                      Icons.chevron_right,
                      size: 15,
                      color: Colors.white.withValues(alpha: 0.45),
                    ),
                    Text(
                      keyText,
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: Colors.white.withValues(alpha: 0.65),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                // Inline editable bold title
                TextField(
                  controller: _titleCtrl,
                  onSubmitted: (_) => _commit(),
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                  decoration: const InputDecoration(
                    filled: false,
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                    isDense: true,
                    contentPadding: EdgeInsets.symmetric(vertical: 4),
                  ),
                ),
                const SizedBox(height: 10),
                Expanded(
                  child: _tabIndex == 1
                      ? _buildHistoryTab()
                      : ListView(
                          children: [
                            // Key-value properties card
                            Container(
                              decoration: BoxDecoration(
                                color: Colors.black.withValues(alpha: 0.22),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: Colors.white.withValues(alpha: 0.1),
                                ),
                              ),
                              child: Column(
                                children: [
                                  _PropertyRow(
                                    icon: Icons.radio_button_checked,
                                    label: 'Status',
                                    trailing: PopupMenuButton<String>(
                                      onSelected: (colId) =>
                                          _commit(columnId: colId),
                                      itemBuilder: (_) => widget.columns
                                          .map((c) => PopupMenuItem(
                                                value: c.id,
                                                child: Text(c.title),
                                              ))
                                          .toList(),
                                      child: _PropertyValuePill(
                                        text: currentCol?.title ?? '—',
                                      ),
                                    ),
                                  ),
                                  _hairline(),
                                  _PropertyRow(
                                    icon: Icons.bookmark_outline,
                                    label: 'Type',
                                    trailing: PopupMenuButton<CardType>(
                                      onSelected: (t) => _commit(itemType: t),
                                      itemBuilder: (_) => CardType.values
                                          .map((t) => PopupMenuItem(
                                                value: t,
                                                child: Text(t.label),
                                              ))
                                          .toList(),
                                      child: _PropertyValuePill(
                                        text: card.itemType.label,
                                      ),
                                    ),
                                  ),
                                  _hairline(),
                                  _PropertyRow(
                                    icon: Icons.signal_cellular_alt_rounded,
                                    label: 'Priority',
                                    trailing: PopupMenuButton<CardPriority>(
                                      onSelected: (p) => _commit(priority: p),
                                      itemBuilder: (_) => CardPriority.values
                                          .map((p) => PopupMenuItem(
                                                value: p,
                                                child: Text(p.label),
                                              ))
                                          .toList(),
                                      child: _PropertyValuePill(
                                        text: card.priority.label,
                                        dotColor:
                                            AppTheme.priorityColor(card.priority),
                                      ),
                                    ),
                                  ),
                                  _hairline(),
                                  _PropertyRow(
                                    icon: Icons.bolt_rounded,
                                    label: 'Story Points',
                                    trailing: PopupMenuButton<int>(
                                      onSelected: (pts) => pts == -1
                                          ? _commit(clearStoryPoints: true)
                                          : _commit(storyPoints: pts),
                                      itemBuilder: (_) => _pointOptions
                                          .map((p) => PopupMenuItem<int>(
                                                value: p ?? -1,
                                                child: Text(
                                                    p == null ? 'None' : '$p pts'),
                                              ))
                                          .toList(),
                                      child: _PropertyValuePill(
                                        text: card.storyPoints != null
                                            ? '${card.storyPoints} pts'
                                            : 'None',
                                      ),
                                    ),
                                  ),
                                  _hairline(),
                                  _PropertyRow(
                                    icon: Icons.directions_run_rounded,
                                    label: 'Sprint',
                                    trailing: PopupMenuButton<String>(
                                      onSelected: (id) => id == '__none__'
                                          ? _commit(clearSprint: true)
                                          : _commit(sprintId: id),
                                      itemBuilder: (_) => [
                                        const PopupMenuItem(
                                          value: '__none__',
                                          child: Text('Backlog (No Sprint)'),
                                        ),
                                        ...widget.sprints.map(
                                          (s) => PopupMenuItem(
                                            value: s.id,
                                            child: Text(s.name),
                                          ),
                                        ),
                                      ],
                                      child: _PropertyValuePill(
                                        text: currentSprint?.name ?? 'Backlog',
                                      ),
                                    ),
                                  ),
                                  _hairline(),
                                  _PropertyRow(
                                    icon: Icons.people_outline,
                                    label: 'Assignees',
                                    trailing: InkWell(
                                      onTap: () => _pickAssignees(
                                        current: card.assignees,
                                        onChanged: (next) =>
                                            _commit(assignees: next),
                                      ),
                                      borderRadius: BorderRadius.circular(999),
                                      child: card.assignees.isEmpty
                                          ? const _PropertyValuePill(
                                              text: 'Unassigned',
                                            )
                                          : Row(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                AvatarStack(
                                                  users: card.assignees,
                                                  size: 22,
                                                ),
                                                const SizedBox(width: 4),
                                                Icon(
                                                  Icons.keyboard_arrow_down,
                                                  size: 15,
                                                  color: Colors.white
                                                      .withValues(alpha: 0.6),
                                                ),
                                              ],
                                            ),
                                    ),
                                  ),
                                  _hairline(),
                                  // Labels row
                                  Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 10,
                                    ),
                                    child: Wrap(
                                      spacing: 6,
                                      runSpacing: 6,
                                      crossAxisAlignment:
                                          WrapCrossAlignment.center,
                                      children: [
                                        ...card.labels.map((label) {
                                          final color =
                                              AppTheme.labelColor(label);
                                          return Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 8,
                                              vertical: 3,
                                            ),
                                            decoration: BoxDecoration(
                                              color: Colors.white
                                                  .withValues(alpha: 0.1),
                                              borderRadius:
                                                  BorderRadius.circular(999),
                                            ),
                                            child: Row(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                Container(
                                                  width: 6,
                                                  height: 6,
                                                  decoration: BoxDecoration(
                                                    color: color,
                                                    shape: BoxShape.circle,
                                                  ),
                                                ),
                                                const SizedBox(width: 5),
                                                Text(
                                                  label,
                                                  style: const TextStyle(
                                                    fontSize: 11.5,
                                                    color: Colors.white,
                                                  ),
                                                ),
                                                const SizedBox(width: 4),
                                                InkWell(
                                                  onTap: () {
                                                    final next = card.labels
                                                        .where((l) => l != label)
                                                        .toList();
                                                    _commit(labels: next);
                                                  },
                                                  child: Icon(
                                                    Icons.close,
                                                    size: 12,
                                                    color: Colors.white
                                                        .withValues(alpha: 0.6),
                                                  ),
                                                ),
                                              ],
                                            ),
                                          );
                                        }),
                                        if (_addingLabel)
                                          SizedBox(
                                            width: 90,
                                            child: TextField(
                                              controller: _newLabelCtrl,
                                              autofocus: true,
                                              onSubmitted: (_) => _submitLabel(),
                                              style: const TextStyle(
                                                fontSize: 12,
                                                color: Colors.white,
                                              ),
                                              decoration: const InputDecoration(
                                                hintText: 'Label...',
                                                hintStyle: TextStyle(
                                                    color: Colors.white54),
                                                filled: false,
                                                isDense: true,
                                                border: InputBorder.none,
                                                contentPadding: EdgeInsets.zero,
                                              ),
                                            ),
                                          )
                                        else
                                          InkWell(
                                            onTap: () => setState(
                                                () => _addingLabel = true),
                                            borderRadius:
                                                BorderRadius.circular(999),
                                            child: Container(
                                              padding: const EdgeInsets.all(4),
                                              decoration: BoxDecoration(
                                                color: Colors.white
                                                    .withValues(alpha: 0.1),
                                                shape: BoxShape.circle,
                                              ),
                                              child: const Icon(
                                                Icons.add,
                                                size: 13,
                                                color: Colors.white70,
                                              ),
                                            ),
                                          ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 12),
                            // Subtasks card
                            Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: Colors.black.withValues(alpha: 0.22),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: Colors.white.withValues(alpha: 0.1),
                                ),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Text(
                                        'Subtasks',
                                        style: TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w600,
                                          color: Colors.white
                                              .withValues(alpha: 0.7),
                                        ),
                                      ),
                                      const Spacer(),
                                      if (card.subtasks.isNotEmpty)
                                        Text(
                                          '${card.completedSubtasks}/${card.subtasks.length}',
                                          style: TextStyle(
                                            fontSize: 11.5,
                                            fontWeight: FontWeight.w600,
                                            color: Colors.white
                                                .withValues(alpha: 0.6),
                                          ),
                                        ),
                                    ],
                                  ),
                                  if (card.subtasks.isNotEmpty) ...[
                                    const SizedBox(height: 6),
                                    ClipRRect(
                                      borderRadius: BorderRadius.circular(4),
                                      child: LinearProgressIndicator(
                                        value: card.completedSubtasks /
                                            card.subtasks.length,
                                        minHeight: 3,
                                        backgroundColor:
                                            Colors.white.withValues(alpha: 0.1),
                                        valueColor:
                                            const AlwaysStoppedAnimation(
                                          Color(0xFF22C55E),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: 8),
                                  ] else
                                    const SizedBox(height: 6),
                                  ...card.subtasks.map(
                                    (sub) => Padding(
                                      padding: const EdgeInsets.symmetric(
                                          vertical: 4),
                                      child: Row(
                                        children: [
                                          InkWell(
                                            onTap: () =>
                                                widget.onToggleSubtask(sub),
                                            borderRadius:
                                                BorderRadius.circular(999),
                                            child: Icon(
                                              sub.completed
                                                  ? Icons.check_circle_rounded
                                                  : Icons
                                                      .radio_button_unchecked,
                                              size: 16,
                                              color: sub.completed
                                                  ? const Color(0xFF22C55E)
                                                  : Colors.white
                                                      .withValues(alpha: 0.55),
                                            ),
                                          ),
                                          const SizedBox(width: 8),
                                          Expanded(
                                            child: Text(
                                              sub.title,
                                              style: TextStyle(
                                                fontSize: 12.5,
                                                decoration: sub.completed
                                                    ? TextDecoration.lineThrough
                                                    : null,
                                                color: sub.completed
                                                    ? Colors.white
                                                        .withValues(alpha: 0.45)
                                                    : Colors.white
                                                        .withValues(alpha: 0.92),
                                              ),
                                            ),
                                          ),
                                          InkWell(
                                            onTap: () => _pickAssignees(
                                              current: sub.assignees,
                                              onChanged: (next) => widget
                                                  .onUpdateSubtaskAssignees(
                                                      sub, next),
                                            ),
                                            borderRadius:
                                                BorderRadius.circular(999),
                                            child: sub.assignees.isEmpty
                                                ? Padding(
                                                    padding: const EdgeInsets
                                                        .symmetric(
                                                        horizontal: 4),
                                                    child: Icon(
                                                      Icons
                                                          .person_add_alt_1_outlined,
                                                      size: 14,
                                                      color: Colors.white
                                                          .withValues(
                                                              alpha: 0.5),
                                                    ),
                                                  )
                                                : Padding(
                                                    padding: const EdgeInsets
                                                        .symmetric(
                                                        horizontal: 4),
                                                    child: AvatarStack(
                                                      users: sub.assignees,
                                                      size: 18,
                                                      maxVisible: 2,
                                                    ),
                                                  ),
                                          ),
                                          InkWell(
                                            onTap: () =>
                                                widget.onDeleteSubtask(sub.id),
                                            child: Icon(
                                              Icons.close,
                                              size: 14,
                                              color: Colors.white
                                                  .withValues(alpha: 0.4),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Row(
                                    children: [
                                      Icon(
                                        Icons.add,
                                        size: 15,
                                        color: Colors.white
                                            .withValues(alpha: 0.55),
                                      ),
                                      const SizedBox(width: 6),
                                      Expanded(
                                        child: TextField(
                                          controller: _subtaskCtrl,
                                          onSubmitted: (_) => _submitSubtask(),
                                          style: const TextStyle(
                                            fontSize: 12.5,
                                            color: Colors.white,
                                          ),
                                          decoration: InputDecoration(
                                            hintText: 'Add subtask...',
                                            hintStyle: TextStyle(
                                              fontSize: 12.5,
                                              color: Colors.white
                                                  .withValues(alpha: 0.45),
                                            ),
                                            filled: false,
                                            isDense: true,
                                            border: InputBorder.none,
                                            enabledBorder: InputBorder.none,
                                            focusedBorder: InputBorder.none,
                                            contentPadding:
                                                const EdgeInsets.symmetric(
                                                    vertical: 4),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 12),
                            // Markdown Notes card
                            Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: Colors.black.withValues(alpha: 0.22),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: Colors.white.withValues(alpha: 0.1),
                                ),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Text(
                                        'Notes (Markdown)',
                                        style: TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w600,
                                          color: Colors.white
                                              .withValues(alpha: 0.7),
                                        ),
                                      ),
                                      const Spacer(),
                                      InkWell(
                                        onTap: () {
                                          if (_editingNotes) {
                                            _commit();
                                          }
                                          setState(() =>
                                              _editingNotes = !_editingNotes);
                                        },
                                        borderRadius: BorderRadius.circular(6),
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 8,
                                            vertical: 3,
                                          ),
                                          decoration: BoxDecoration(
                                            color: Colors.white
                                                .withValues(alpha: 0.12),
                                            borderRadius:
                                                BorderRadius.circular(6),
                                          ),
                                          child: Text(
                                            _editingNotes ? 'Done' : 'Edit',
                                            style: const TextStyle(
                                              fontSize: 11,
                                              fontWeight: FontWeight.w600,
                                              color: Colors.white,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 8),
                                  if (_editingNotes)
                                    TextField(
                                      controller: _descCtrl,
                                      maxLines: 8,
                                      style: const TextStyle(
                                        fontSize: 12.5,
                                        fontFamily: 'monospace',
                                        color: Colors.white,
                                        height: 1.45,
                                      ),
                                      decoration: InputDecoration(
                                        hintText:
                                            '# Goal\nWrite **markdown** notes here...',
                                        hintStyle: TextStyle(
                                          color: Colors.white
                                              .withValues(alpha: 0.4),
                                        ),
                                        filled: false,
                                        border: InputBorder.none,
                                        enabledBorder: InputBorder.none,
                                        focusedBorder: InputBorder.none,
                                        contentPadding: EdgeInsets.zero,
                                      ),
                                    )
                                  else
                                    GestureDetector(
                                      onDoubleTap: () => setState(
                                          () => _editingNotes = true),
                                      child: card.description.trim().isEmpty
                                          ? Text(
                                              'No notes yet. Click Edit to write Markdown.',
                                              style: TextStyle(
                                                fontSize: 12.5,
                                                color: Colors.white
                                                    .withValues(alpha: 0.45),
                                              ),
                                            )
                                          : MarkdownBody(
                                              data: card.description,
                                              styleSheet: MarkdownStyleSheet(
                                                p: TextStyle(
                                                  fontSize: 12.5,
                                                  color: Colors.white
                                                      .withValues(alpha: 0.88),
                                                  height: 1.45,
                                                ),
                                                h1: const TextStyle(
                                                  fontSize: 15,
                                                  fontWeight: FontWeight.w700,
                                                  color: Colors.white,
                                                ),
                                                h2: const TextStyle(
                                                  fontSize: 13.5,
                                                  fontWeight: FontWeight.w700,
                                                  color: Colors.white,
                                                ),
                                                listBullet: TextStyle(
                                                  color: Colors.white
                                                      .withValues(alpha: 0.8),
                                                ),
                                                code: const TextStyle(
                                                  fontSize: 11.5,
                                                  fontFamily: 'monospace',
                                                  color: Color(0xFFFDE68A),
                                                  backgroundColor:
                                                      Color(0x33000000),
                                                ),
                                                codeblockDecoration:
                                                    BoxDecoration(
                                                  color: Colors.black
                                                      .withValues(alpha: 0.35),
                                                  borderRadius:
                                                      BorderRadius.circular(8),
                                                ),
                                              ),
                                            ),
                                    ),
                                ],
                              ),
                            ),
                          ],
                        ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _hairline() => Divider(
        height: 1,
        color: Colors.white.withValues(alpha: 0.08),
      );

  Widget _buildHistoryTab() {
    if (widget.history.isEmpty) {
      return Center(
        child: Text(
          'No changes recorded yet.',
          style: TextStyle(
            fontSize: 12.5,
            color: Colors.white.withValues(alpha: 0.55),
          ),
        ),
      );
    }
    return ListView.separated(
      itemCount: widget.history.length,
      separatorBuilder: (_, _) => _hairline(),
      itemBuilder: (context, index) {
        final entry = widget.history[index];
        final hh = entry.timestamp.hour.toString().padLeft(2, '0');
        final mm = entry.timestamp.minute.toString().padLeft(2, '0');
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
          child: Row(
            children: [
              Icon(
                Icons.history,
                size: 15,
                color: Colors.white.withValues(alpha: 0.6),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  entry.summary,
                  style: const TextStyle(
                    fontSize: 12.5,
                    color: Colors.white,
                  ),
                ),
              ),
              Text(
                '$hh:$mm',
                style: TextStyle(
                  fontSize: 11,
                  color: Colors.white.withValues(alpha: 0.5),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _SegmentTab extends StatelessWidget {
  const _SegmentTab({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(999),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 6),
          decoration: BoxDecoration(
            color: selected
                ? Colors.white.withValues(alpha: 0.16)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(999),
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              color: Colors.white.withValues(alpha: selected ? 1.0 : 0.65),
            ),
          ),
        ),
      ),
    );
  }
}

class _PropertyRow extends StatelessWidget {
  const _PropertyRow({
    required this.icon,
    required this.label,
    required this.trailing,
  });

  final IconData icon;
  final String label;
  final Widget trailing;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      child: Row(
        children: [
          Icon(icon, size: 15, color: Colors.white.withValues(alpha: 0.65)),
          const SizedBox(width: 8),
          Text(
            label,
            style: TextStyle(
              fontSize: 12.5,
              color: Colors.white.withValues(alpha: 0.72),
            ),
          ),
          const Spacer(),
          trailing,
        ],
      ),
    );
  }
}

class _PropertyValuePill extends StatelessWidget {
  const _PropertyValuePill({required this.text, this.dotColor});

  final String text;
  final Color? dotColor;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (dotColor != null) ...[
          Container(
            width: 7,
            height: 7,
            decoration: BoxDecoration(color: dotColor, shape: BoxShape.circle),
          ),
          const SizedBox(width: 6),
        ],
        Text(
          text,
          style: const TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w600,
            color: Colors.white,
          ),
        ),
        const SizedBox(width: 2),
        Icon(
          Icons.keyboard_arrow_down,
          size: 15,
          color: Colors.white.withValues(alpha: 0.6),
        ),
      ],
    );
  }
}
