class Subtask {
  const Subtask({
    required this.id,
    required this.cardId,
    required this.title,
    this.completed = false,
    this.position = 0,
  });

  final String id;
  final String cardId;
  final String title;
  final bool completed;
  final int position;

  Subtask copyWith({
    String? id,
    String? cardId,
    String? title,
    bool? completed,
    int? position,
  }) {
    return Subtask(
      id: id ?? this.id,
      cardId: cardId ?? this.cardId,
      title: title ?? this.title,
      completed: completed ?? this.completed,
      position: position ?? this.position,
    );
  }

  factory Subtask.fromJson(Map<String, dynamic> json) {
    final rawCompleted = json['completed'];
    return Subtask(
      id: json['id'].toString(),
      cardId: (json['card_id'] ?? json['cardId'] ?? '').toString(),
      title: (json['title'] ?? '').toString(),
      completed: rawCompleted == true || rawCompleted == 1,
      position: (json['position'] as num?)?.toInt() ?? 0,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'card_id': cardId,
      'title': title,
      'completed': completed,
      'position': position,
    };
  }
}
