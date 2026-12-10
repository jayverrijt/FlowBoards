import 'auth_user.dart';
import 'subtask.dart';

enum CardPriority {
  none,
  low,
  medium,
  high,
  urgent;

  String get label => switch (this) {
        CardPriority.none => 'None',
        CardPriority.low => 'Low',
        CardPriority.medium => 'Medium',
        CardPriority.high => 'High',
        CardPriority.urgent => 'Urgent',
      };

  static CardPriority fromJson(String? value) {
    return CardPriority.values.firstWhere(
      (p) => p.name == value?.toLowerCase(),
      orElse: () => CardPriority.medium,
    );
  }
}

enum CardType {
  story,
  bug,
  task,
  improvement,
  epic;

  String get label => switch (this) {
        CardType.story => 'User Story',
        CardType.bug => 'Bugfix',
        CardType.task => 'Task',
        CardType.improvement => 'Improvement',
        CardType.epic => 'Epic',
      };

  static CardType fromJson(String? value) {
    return CardType.values.firstWhere(
      (t) => t.name == value?.toLowerCase(),
      orElse: () => CardType.story,
    );
  }
}

class CardItem {
  const CardItem({
    required this.id,
    required this.columnId,
    required this.title,
    this.sprintId,
    this.itemKey = '',
    this.itemType = CardType.story,
    this.description = '',
    this.priority = CardPriority.medium,
    this.storyPoints,
    this.labels = const [],
    this.subtasks = const [],
    this.assignees = const [],
    this.dueDate,
    this.position = 0,
    this.createdAt,
    this.updatedAt,
  });

  final String id;
  final String columnId;
  final String? sprintId;
  final String itemKey;
  final CardType itemType;
  final String title;
  final String description;
  final CardPriority priority;
  final int? storyPoints;
  final List<String> labels;
  final List<Subtask> subtasks;
  final List<AuthUser> assignees;
  final DateTime? dueDate;
  final int position;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  int get completedSubtasks => subtasks.where((s) => s.completed).length;

  String displayKey(int fallbackIndex) {
    if (itemKey.isNotEmpty) return itemKey;
    return 'FLOW-${fallbackIndex + 1}';
  }

  CardItem copyWith({
    String? id,
    String? columnId,
    String? sprintId,
    bool clearSprint = false,
    String? itemKey,
    CardType? itemType,
    String? title,
    String? description,
    CardPriority? priority,
    int? storyPoints,
    bool clearStoryPoints = false,
    List<String>? labels,
    List<Subtask>? subtasks,
    List<AuthUser>? assignees,
    DateTime? dueDate,
    bool clearDueDate = false,
    int? position,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return CardItem(
      id: id ?? this.id,
      columnId: columnId ?? this.columnId,
      sprintId: clearSprint ? null : (sprintId ?? this.sprintId),
      itemKey: itemKey ?? this.itemKey,
      itemType: itemType ?? this.itemType,
      title: title ?? this.title,
      description: description ?? this.description,
      priority: priority ?? this.priority,
      storyPoints: clearStoryPoints ? null : (storyPoints ?? this.storyPoints),
      labels: labels ?? this.labels,
      subtasks: subtasks ?? this.subtasks,
      assignees: assignees ?? this.assignees,
      dueDate: clearDueDate ? null : (dueDate ?? this.dueDate),
      position: position ?? this.position,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  factory CardItem.fromJson(Map<String, dynamic> json) {
    final rawSubtasks = json['subtasks'] as List<dynamic>? ?? const [];
    final rawAssignees = json['assignees'] as List<dynamic>? ?? const [];
    return CardItem(
      id: json['id'].toString(),
      columnId: (json['column_id'] ?? json['columnId'] ?? '').toString(),
      sprintId: (json['sprint_id'] ?? json['sprintId'])?.toString(),
      itemKey: (json['item_key'] ?? json['itemKey'] ?? '').toString(),
      itemType:
          CardType.fromJson((json['item_type'] ?? json['itemType'])?.toString()),
      title: (json['title'] ?? '').toString(),
      description: (json['description'] ?? '').toString(),
      priority: CardPriority.fromJson(json['priority']?.toString()),
      storyPoints: (json['story_points'] as num?)?.toInt(),
      labels: (json['labels'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          const [],
      subtasks: rawSubtasks
          .map((s) => Subtask.fromJson(Map<String, dynamic>.from(s as Map)))
          .toList()
        ..sort((a, b) => a.position.compareTo(b.position)),
      assignees: rawAssignees
          .map((u) => AuthUser.fromJson(Map<String, dynamic>.from(u as Map)))
          .toList(),
      dueDate: _parseDate(json['due_date'] ?? json['dueDate']),
      position: (json['position'] as num?)?.toInt() ?? 0,
      createdAt: _parseDate(json['created_at'] ?? json['createdAt']),
      updatedAt: _parseDate(json['updated_at'] ?? json['updatedAt']),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'column_id': columnId,
      if (sprintId != null) 'sprint_id': sprintId,
      'item_key': itemKey,
      'item_type': itemType.name,
      'title': title,
      'description': description,
      'priority': priority.name,
      if (storyPoints != null) 'story_points': storyPoints,
      'labels': labels,
      'subtasks': subtasks.map((s) => s.toJson()).toList(),
      'assignee_ids': assignees.map((a) => a.id).toList(),
      if (dueDate != null) 'due_date': dueDate!.toIso8601String(),
      'position': position,
    };
  }

  static DateTime? _parseDate(dynamic value) {
    if (value == null) return null;
    return DateTime.tryParse(value.toString());
  }
}
