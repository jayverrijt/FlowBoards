import 'card_item.dart';

class BoardColumn {
  const BoardColumn({
    required this.id,
    required this.boardId,
    required this.title,
    this.position = 0,
    this.cards = const [],
  });

  final String id;
  final String boardId;
  final String title;
  final int position;
  final List<CardItem> cards;

  BoardColumn copyWith({
    String? id,
    String? boardId,
    String? title,
    int? position,
    List<CardItem>? cards,
  }) {
    return BoardColumn(
      id: id ?? this.id,
      boardId: boardId ?? this.boardId,
      title: title ?? this.title,
      position: position ?? this.position,
      cards: cards ?? this.cards,
    );
  }

  factory BoardColumn.fromJson(Map<String, dynamic> json) {
    final rawCards = json['cards'] as List<dynamic>? ?? const [];
    final cards = rawCards
        .map((c) => CardItem.fromJson(Map<String, dynamic>.from(c as Map)))
        .toList()
      ..sort((a, b) => a.position.compareTo(b.position));

    return BoardColumn(
      id: json['id'].toString(),
      boardId: (json['board_id'] ?? json['boardId'] ?? '').toString(),
      title: (json['title'] ?? '').toString(),
      position: (json['position'] as num?)?.toInt() ?? 0,
      cards: cards,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'board_id': boardId,
      'title': title,
      'position': position,
    };
  }
}
