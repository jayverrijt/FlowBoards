import 'package:flutter/material.dart';
import 'package:flutter_markdown_plus/flutter_markdown_plus.dart';

import '../models/board.dart';
import '../models/card_item.dart';
import '../services/rest_board_repository.dart';
import 'widgets/card_tile.dart';
import 'widgets/desktop_window_shell.dart';
import 'widgets/user_avatar.dart';

class PublicBoardScreen extends StatefulWidget {
  const PublicBoardScreen({
    super.key,
    required this.serverUrl,
    required this.shareToken,
    this.onBackToLogin,
  });

  final String serverUrl;
  final String shareToken;
  final VoidCallback? onBackToLogin;

  @override
  State<PublicBoardScreen> createState() => _PublicBoardScreenState();
}

class _PublicBoardScreenState extends State<PublicBoardScreen> {
  Board? _board;
  String? _error;
  bool _loading = true;
  CardItem? _selectedCard;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final repo = RestBoardRepository(baseUrl: widget.serverUrl);
      final board = await repo.getPublicBoard(widget.shareToken);
      if (!mounted) return;
      setState(() {
        _board = board;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final isWide = width >= 900;
    final columnWidth = width < 600
        ? (width * 0.82).clamp(250.0, 320.0)
        : 290.0;

    return DesktopWindowShell(
      darkControls: false,
      child: Scaffold(
        body: Container(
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
          child: Padding(
            padding: isWide
                ? const EdgeInsets.all(14)
                : EdgeInsets.zero,
            child: Row(
              children: [
                Expanded(
                  child: Container(
                    decoration: BoxDecoration(
                      color: const Color(0xFFFAFAFC),
                      borderRadius: isWide
                          ? BorderRadius.circular(14)
                          : BorderRadius.zero,
                      boxShadow: isWide
                          ? [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.22),
                                blurRadius: 24,
                                offset: const Offset(0, 8),
                              ),
                            ]
                          : null,
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: Column(
                      children: [
                        // Header
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 16, vertical: 10),
                          decoration: const BoxDecoration(
                            color: Colors.white,
                            border: Border(
                              bottom: BorderSide(color: Color(0xFFEAECEF)),
                            ),
                          ),
                          child: Row(
                            children: [
                              if (widget.onBackToLogin != null) ...[
                                IconButton(
                                  tooltip: 'Back to Sign In',
                                  onPressed: widget.onBackToLogin,
                                  icon: const Icon(Icons.arrow_back, size: 19),
                                ),
                                const SizedBox(width: 4),
                              ],
                              Text(
                                _board?.icon ?? '📋',
                                style: const TextStyle(fontSize: 18),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  _board?.title ?? 'Shared Board',
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w700,
                                    color: Color(0xFF111827),
                                  ),
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 10, vertical: 4),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFEEF2FF),
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: const Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(Icons.visibility_outlined,
                                        size: 14, color: Color(0xFF4F46E5)),
                                    SizedBox(width: 5),
                                    Text(
                                      'Public Read-Only',
                                      style: TextStyle(
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w600,
                                        color: Color(0xFF4F46E5),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 6),
                              IconButton(
                                tooltip: 'Refresh',
                                onPressed: _load,
                                icon: const Icon(Icons.refresh, size: 19),
                              ),
                            ],
                          ),
                        ),
                        Expanded(
                          child: _loading
                              ? const Center(child: CircularProgressIndicator())
                              : _error != null
                                  ? Center(
                                      child: Padding(
                                        padding: const EdgeInsets.all(24),
                                        child: Text(
                                          _error!,
                                          style: const TextStyle(
                                              color: Colors.redAccent),
                                        ),
                                      ),
                                    )
                                  : _board == null
                                      ? const Center(
                                          child: Text('Board not found'),
                                        )
                                      : ListView(
                                          scrollDirection: Axis.horizontal,
                                          padding: const EdgeInsets.all(16),
                                          children: _board!.columns.map((col) {
                                            return Container(
                                              width: columnWidth,
                                              margin: const EdgeInsets.only(
                                                  right: 12),
                                              decoration: BoxDecoration(
                                                color: const Color(0xFFF1F2F6),
                                                borderRadius:
                                                    BorderRadius.circular(12),
                                                border: Border.all(
                                                    color: const Color(
                                                        0xFFE5E7EB)),
                                              ),
                                              child: Column(
                                                children: [
                                                  Padding(
                                                    padding:
                                                        const EdgeInsets.fromLTRB(
                                                            12, 10, 12, 8),
                                                    child: Row(
                                                      children: [
                                                        Expanded(
                                                          child: Text(
                                                            col.title,
                                                            style:
                                                                const TextStyle(
                                                              fontSize: 13.5,
                                                              fontWeight:
                                                                  FontWeight
                                                                      .w700,
                                                              color: Color(
                                                                  0xFF111827),
                                                            ),
                                                          ),
                                                        ),
                                                        Text(
                                                          '${col.cards.length}',
                                                          style:
                                                              const TextStyle(
                                                            fontSize: 12.5,
                                                            fontWeight:
                                                                FontWeight.w600,
                                                            color: Color(
                                                                0xFF9CA3AF),
                                                          ),
                                                        ),
                                                      ],
                                                    ),
                                                  ),
                                                  Expanded(
                                                    child: ListView.separated(
                                                      padding: const EdgeInsets
                                                          .fromLTRB(8, 2, 8, 10),
                                                      itemCount:
                                                          col.cards.length,
                                                      separatorBuilder: (_, _) =>
                                                          const SizedBox(
                                                              height: 8),
                                                      itemBuilder: (_, idx) {
                                                        final card =
                                                            col.cards[idx];
                                                        return CardTile(
                                                          card: card,
                                                          index: idx,
                                                          isSelected:
                                                              _selectedCard?.id ==
                                                                  card.id,
                                                          onTap: () => setState(
                                                            () =>
                                                                _selectedCard =
                                                                    card,
                                                          ),
                                                        );
                                                      },
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            );
                                          }).toList(),
                                        ),
                        ),
                      ],
                    ),
                  ),
                ),
                if (isWide && _selectedCard != null)
                  _ReadOnlyInspector(
                    card: _selectedCard!,
                    onClose: () => setState(() => _selectedCard = null),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ReadOnlyInspector extends StatelessWidget {
  const _ReadOnlyInspector({required this.card, required this.onClose});

  final CardItem card;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 340,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 8, 4, 8),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.black.withValues(alpha: 0.28),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
          ),
          child: ListView(
            children: [
              Row(
                children: [
                  Text(
                    card.displayKey(card.position),
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: Colors.white.withValues(alpha: 0.7),
                    ),
                  ),
                  const Spacer(),
                  IconButton(
                    onPressed: onClose,
                    icon: const Icon(Icons.close, color: Colors.white70, size: 18),
                  ),
                ],
              ),
              Text(
                card.title,
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  Chip(label: Text(card.itemType.label)),
                  Chip(label: Text(card.priority.label)),
                  if (card.storyPoints != null)
                    Chip(label: Text('${card.storyPoints} pts')),
                ],
              ),
              if (card.assignees.isNotEmpty) ...[
                const SizedBox(height: 12),
                AvatarStack(users: card.assignees, size: 26),
              ],
              if (card.subtasks.isNotEmpty) ...[
                const SizedBox(height: 16),
                Text(
                  'Subtasks (${card.completedSubtasks}/${card.subtasks.length})',
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: Colors.white70,
                  ),
                ),
                const SizedBox(height: 6),
                ...card.subtasks.map(
                  (s) => Padding(
                    padding: const EdgeInsets.symmetric(vertical: 3),
                    child: Row(
                      children: [
                        Icon(
                          s.completed
                              ? Icons.check_circle_rounded
                              : Icons.radio_button_unchecked,
                          size: 15,
                          color: s.completed
                              ? const Color(0xFF22C55E)
                              : Colors.white54,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            s.title,
                            style: TextStyle(
                              fontSize: 12.5,
                              color: s.completed ? Colors.white54 : Colors.white,
                              decoration: s.completed
                                  ? TextDecoration.lineThrough
                                  : null,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
              if (card.description.trim().isNotEmpty) ...[
                const SizedBox(height: 16),
                const Text(
                  'Notes',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: Colors.white70,
                  ),
                ),
                const SizedBox(height: 6),
                MarkdownBody(
                  data: card.description,
                  styleSheet: MarkdownStyleSheet(
                    p: const TextStyle(fontSize: 12.5, color: Colors.white),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
