import 'package:flutter/material.dart';

import '../../models/card_item.dart';
import '../../models/sprint.dart';
import '../../theme/app_theme.dart';

class CardFormResult {
  const CardFormResult({
    required this.title,
    required this.description,
    required this.priority,
    required this.itemType,
    required this.storyPoints,
    required this.sprintId,
    required this.labels,
    this.deleted = false,
  });

  final String title;
  final String description;
  final CardPriority priority;
  final CardType itemType;
  final int? storyPoints;
  final String? sprintId;
  final List<String> labels;
  final bool deleted;
}

Future<CardFormResult?> showCardDetailDialog(
  BuildContext context, {
  CardItem? existing,
  List<Sprint> sprints = const [],
  String? defaultSprintId,
}) {
  return showDialog<CardFormResult>(
    context: context,
    builder: (_) => _CardDetailDialog(
      existing: existing,
      sprints: sprints,
      defaultSprintId: defaultSprintId,
    ),
  );
}

class _CardDetailDialog extends StatefulWidget {
  const _CardDetailDialog({
    this.existing,
    this.sprints = const [],
    this.defaultSprintId,
  });

  final CardItem? existing;
  final List<Sprint> sprints;
  final String? defaultSprintId;

  @override
  State<_CardDetailDialog> createState() => _CardDetailDialogState();
}

class _CardDetailDialogState extends State<_CardDetailDialog> {
  late final TextEditingController _titleCtrl;
  late final TextEditingController _descCtrl;
  late final TextEditingController _labelsCtrl;
  late CardPriority _priority;
  late CardType _itemType;
  int? _storyPoints;
  String? _sprintId;

  static const _pointOptions = [null, 1, 2, 3, 5, 8, 13, 21];

  @override
  void initState() {
    super.initState();
    _titleCtrl = TextEditingController(text: widget.existing?.title ?? '');
    _descCtrl =
        TextEditingController(text: widget.existing?.description ?? '');
    _labelsCtrl = TextEditingController(
      text: widget.existing?.labels.join(', ') ?? '',
    );
    _priority = widget.existing?.priority ?? CardPriority.medium;
    _itemType = widget.existing?.itemType ?? CardType.story;
    _storyPoints = widget.existing?.storyPoints;
    _sprintId = widget.existing?.sprintId ?? widget.defaultSprintId;
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _descCtrl.dispose();
    _labelsCtrl.dispose();
    super.dispose();
  }

  void _submit() {
    final title = _titleCtrl.text.trim();
    if (title.isEmpty) return;

    final labels = _labelsCtrl.text
        .split(',')
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();

    Navigator.of(context).pop(
      CardFormResult(
        title: title,
        description: _descCtrl.text.trim(),
        priority: _priority,
        itemType: _itemType,
        storyPoints: _storyPoints,
        sprintId: _sprintId,
        labels: labels,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = widget.existing != null;
    final theme = Theme.of(context);

    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 540),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      isEditing ? 'Edit Work Item' : 'New Work Item',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const Spacer(),
                    IconButton(
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.close),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: _titleCtrl,
                  autofocus: !isEditing,
                  decoration: const InputDecoration(
                    labelText: 'Title',
                    hintText: 'e.g. Implement Sprint burndown',
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<CardType>(
                        isExpanded: true,
                        initialValue: _itemType,
                        decoration: const InputDecoration(labelText: 'Type'),
                        items: CardType.values
                            .map(
                              (t) => DropdownMenuItem(
                                value: t,
                                child: Text(t.label),
                              ),
                            )
                            .toList(),
                        onChanged: (v) {
                          if (v != null) setState(() => _itemType = v);
                        },
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: DropdownButtonFormField<int?>(
                        isExpanded: true,
                        initialValue: _pointOptions.contains(_storyPoints)
                            ? _storyPoints
                            : null,
                        decoration:
                            const InputDecoration(labelText: 'Story Points'),
                        items: _pointOptions
                            .map(
                              (p) => DropdownMenuItem<int?>(
                                value: p,
                                child: Text(p == null ? 'None' : '$p pts'),
                              ),
                            )
                            .toList(),
                        onChanged: (v) => setState(() => _storyPoints = v),
                      ),
                    ),
                  ],
                ),
                if (widget.sprints.isNotEmpty) ...[
                  const SizedBox(height: 14),
                  DropdownButtonFormField<String?>(
                    isExpanded: true,
                    initialValue:
                        widget.sprints.any((s) => s.id == _sprintId)
                            ? _sprintId
                            : null,
                    decoration: const InputDecoration(labelText: 'Sprint'),
                    items: [
                      const DropdownMenuItem<String?>(
                        value: null,
                        child: Text('Backlog (No Sprint)'),
                      ),
                      ...widget.sprints.map(
                        (s) => DropdownMenuItem<String?>(
                          value: s.id,
                          child: Text('${s.name} (${s.status.label})'),
                        ),
                      ),
                    ],
                    onChanged: (v) => setState(() => _sprintId = v),
                  ),
                ],
                const SizedBox(height: 14),
                TextField(
                  controller: _descCtrl,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    labelText: 'Description',
                    hintText: 'Add user story acceptance criteria or bug steps...',
                    alignLabelWithHint: true,
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  'Priority',
                  style: theme.textTheme.labelMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: CardPriority.values.map((p) {
                    final selected = _priority == p;
                    final color = AppTheme.priorityColor(p);
                    return ChoiceChip(
                      label: Text(p.label),
                      selected: selected,
                      selectedColor: color.withValues(alpha: 0.2),
                      onSelected: (_) => setState(() => _priority = p),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: _labelsCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Labels (comma separated)',
                    hintText: 'rust, api, ui',
                  ),
                ),
                const SizedBox(height: 20),
                Row(
                  children: [
                    if (isEditing)
                      TextButton.icon(
                        onPressed: () {
                          Navigator.of(context).pop(
                            const CardFormResult(
                              title: '',
                              description: '',
                              priority: CardPriority.medium,
                              itemType: CardType.story,
                              storyPoints: null,
                              sprintId: null,
                              labels: [],
                              deleted: true,
                            ),
                          );
                        },
                        style: TextButton.styleFrom(
                          foregroundColor: Colors.redAccent,
                        ),
                        icon: const Icon(Icons.delete_outline, size: 18),
                        label: const Text('Delete'),
                      ),
                    const Spacer(),
                    TextButton(
                      onPressed: () => Navigator.of(context).pop(),
                      child: const Text('Cancel'),
                    ),
                    const SizedBox(width: 8),
                    FilledButton(
                      onPressed: _submit,
                      child: Text(isEditing ? 'Save' : 'Create'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
