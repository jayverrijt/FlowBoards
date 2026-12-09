enum SprintStatus {
  planned,
  active,
  completed;

  String get label => switch (this) {
        SprintStatus.planned => 'Planned',
        SprintStatus.active => 'Active',
        SprintStatus.completed => 'Completed',
      };

  static SprintStatus fromJson(String? value) {
    return SprintStatus.values.firstWhere(
      (s) => s.name == value?.toLowerCase(),
      orElse: () => SprintStatus.planned,
    );
  }
}

class Sprint {
  const Sprint({
    required this.id,
    required this.boardId,
    required this.name,
    this.goal = '',
    this.status = SprintStatus.planned,
    this.startDate,
    this.endDate,
  });

  final String id;
  final String boardId;
  final String name;
  final String goal;
  final SprintStatus status;
  final DateTime? startDate;
  final DateTime? endDate;

  Sprint copyWith({
    String? id,
    String? boardId,
    String? name,
    String? goal,
    SprintStatus? status,
    DateTime? startDate,
    DateTime? endDate,
  }) {
    return Sprint(
      id: id ?? this.id,
      boardId: boardId ?? this.boardId,
      name: name ?? this.name,
      goal: goal ?? this.goal,
      status: status ?? this.status,
      startDate: startDate ?? this.startDate,
      endDate: endDate ?? this.endDate,
    );
  }

  factory Sprint.fromJson(Map<String, dynamic> json) {
    return Sprint(
      id: json['id'].toString(),
      boardId: (json['board_id'] ?? json['boardId'] ?? '').toString(),
      name: (json['name'] ?? '').toString(),
      goal: (json['goal'] ?? '').toString(),
      status: SprintStatus.fromJson(json['status']?.toString()),
      startDate: json['start_date'] != null
          ? DateTime.tryParse(json['start_date'].toString())
          : null,
      endDate: json['end_date'] != null
          ? DateTime.tryParse(json['end_date'].toString())
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'board_id': boardId,
      'name': name,
      'goal': goal,
      'status': status.name,
      if (startDate != null) 'start_date': startDate!.toIso8601String(),
      if (endDate != null) 'end_date': endDate!.toIso8601String(),
    };
  }
}
