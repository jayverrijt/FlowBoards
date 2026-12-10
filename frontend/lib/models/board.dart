import 'board_column.dart';
import 'board_member.dart';
import 'sprint.dart';

class Board {
  const Board({
    required this.id,
    this.ownerId = '',
    required this.title,
    this.description = '',
    this.icon = '⚡',
    this.themeHex = '#7C6AE6',
    this.shareToken,
    this.role = 'owner',
    this.columns = const [],
    this.sprints = const [],
    this.members = const [],
    this.createdAt,
  });

  final String id;
  final String ownerId;
  final String title;
  final String description;
  final String icon;
  final String themeHex;
  final String? shareToken;
  final String role;
  final List<BoardColumn> columns;
  final List<Sprint> sprints;
  final List<BoardMember> members;
  final DateTime? createdAt;

  bool get isSharedWithMe => role != 'owner';

  int get totalCards =>
      columns.fold(0, (sum, col) => sum + col.cards.length);

  int get totalStoryPoints => columns.fold(
        0,
        (sum, col) =>
            sum + col.cards.fold(0, (s, c) => s + (c.storyPoints ?? 0)),
      );

  Board copyWith({
    String? id,
    String? ownerId,
    String? title,
    String? description,
    String? icon,
    String? themeHex,
    String? shareToken,
    String? role,
    List<BoardColumn>? columns,
    List<Sprint>? sprints,
    List<BoardMember>? members,
    DateTime? createdAt,
  }) {
    return Board(
      id: id ?? this.id,
      ownerId: ownerId ?? this.ownerId,
      title: title ?? this.title,
      description: description ?? this.description,
      icon: icon ?? this.icon,
      themeHex: themeHex ?? this.themeHex,
      shareToken: shareToken ?? this.shareToken,
      role: role ?? this.role,
      columns: columns ?? this.columns,
      sprints: sprints ?? this.sprints,
      members: members ?? this.members,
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

    final rawMembers = json['members'] as List<dynamic>? ?? const [];
    final members = rawMembers
        .map((m) => BoardMember.fromJson(Map<String, dynamic>.from(m as Map)))
        .toList();

    return Board(
      id: json['id'].toString(),
      ownerId: (json['owner_id'] ?? json['ownerId'] ?? '').toString(),
      title: (json['title'] ?? '').toString(),
      description: (json['description'] ?? '').toString(),
      icon: (json['icon'] ?? '⚡').toString(),
      themeHex: (json['theme_hex'] ?? json['themeHex'] ?? '#7C6AE6').toString(),
      shareToken: (json['share_token'] ?? json['shareToken'])?.toString(),
      role: (json['role'] ?? 'owner').toString(),
      columns: columns,
      sprints: sprints,
      members: members,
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
