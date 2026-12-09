import 'board_column.dart';
import 'sprint.dart';

class Board {
  const Board({
    required this.id,
    required this.title,
    this.description = '',
    this.icon = '⚡',
    this.themeHex = '#7C6AE6',
    this.shareToken,
    this.columns = const [],
    this.sprints = const [],
    this.createdAt,
  });

  final String id;
  final String title;
  final String description;
  final String icon;
  final String themeHex;
  final String? shareToken;
  final List<BoardColumn> columns;
  final List<Sprint> sprints;
  final DateTime? createdAt;

  int get totalCards =>
      columns.fold(0, (sum, col) => sum + col.cards.length);

  int get totalStoryPoints => columns.fold(
        0,
        (sum, col) =>
            sum +
            col.cards.fold(0, (s, c) => s + (c.storyPoints ?? 0)),
      );

  Board copyWith({
    String? id,
    String? title,
    String? description,
    String? icon,
    String? themeHex,
    List<BoardColumn>? columns,
    List<Sprint>? sprints,
    DateTime? createdAt,
  }) {
    return Board(
      id: id ?? this.id,
      title: title ?? this.title,
      description: description ?? this.description,
      icon: icon ?? this.icon,
      themeHex: themeHex ?? this.themeHex,
      columns: columns ?? this.columns,
      sprints: sprints ?? this.sprints,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  factory Board.fromJson(Map<String, dynamic> json) {
    final rawCols = json['columns'] as List<dynamic>? ?? const [];
    final columns = rawCols
        .map((c) => BoardColumn.fromJson(Map<String, dynamic>.from(c as Map)))
        .toList()
      ..sort((a, b) => a.position.compareTo(b.position));

    final rawSprints = json['sprints'] as List<dynamic>? ?? const [];
    final sprints = rawSprints
        .map((s) => Sprint.fromJson(Map<String, dynamic>.from(s as Map)))
        .toList();

    return Board(
      id: json['id'].toString(),
      title: (json['title'] ?? '').toString(),
      description: (json['description'] ?? '').toString(),
      icon: (json['icon'] ?? '⚡').toString(),
      themeHex: (json['theme_hex'] ?? json['themeHex'] ?? '#7C6AE6').toString(),
      shareToken: (json['share_token'] ?? json['shareToken'])?.toString(),
      columns: columns,
      sprints: sprints,
      createdAt: DateTime.tryParse(
        (json['created_at'] ?? json['createdAt'] ?? '').toString(),
      ),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'description': description,
      'icon': icon,
      'theme_hex': themeHex,
    };
  }
}
