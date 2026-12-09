import 'package:flutter/material.dart';

import '../../models/board_column.dart';
import '../../models/card_item.dart';
import 'card_tile.dart';

class KanbanColumnWidget extends StatelessWidget {
  const KanbanColumnWidget({
    super.key,
    required this.column,
    required this.columnIndex,
    required this.cards,
    required this.selectedCardId,
    required this.width,
    required this.onAddCard,
    required this.onCardTap,
    required this.onCardDropped,
    required this.onRenameColumn,
    required this.onDeleteColumn,
  });

  final BoardColumn column;
  final int columnIndex;
  final List<CardItem> cards;
  final String? selectedCardId;
  final double width;
  final VoidCallback onAddCard;
  final ValueChanged<CardItem> onCardTap;
  final void Function(CardItem card, int targetPosition) onCardDropped;
  final VoidCallback onRenameColumn;
  final VoidCallback onDeleteColumn;

  Widget _statusIcon() {
    final name = column.title.toLowerCase();
    if (name.contains('done') || name.contains('complete')) {
      return const Icon(
        Icons.check_circle,
        size: 15,
        color: Color(0xFF22C55E),
      );
    }
    if (name.contains('progress')) {
      return const Icon(
        Icons.timelapse_rounded,
        size: 15,
        color: Color(0xFFF59E0B),
      );
    }
    if (name.contains('review')) {
      return const Icon(
        Icons.visibility_rounded,
        size: 15,
        color: Color(0xFFF97316),
      );
    }
    return const Icon(
      Icons.radio_button_unchecked,
      size: 15,
      color: Color(0xFF9CA3AF),
    );
  }

  @override
  Widget build(BuildContext context) {
    return DragTarget<CardItem>(
      onWillAcceptWithDetails: (_) => true,
      onAcceptWithDetails: (details) {
        onCardDropped(details.data, cards.length);
      },
      builder: (context, candidateData, rejectedData) {
        final isHovering = candidateData.isNotEmpty;

        return AnimatedContainer(
          duration: const Duration(milliseconds: 140),
          width: width,
          margin: const EdgeInsets.only(right: 12),
          decoration: BoxDecoration(
            color: const Color(0xFFF1F2F6),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: isHovering
                  ? const Color(0xFF6366F1)
                  : const Color(0xFFE5E7EB),
              width: isHovering ? 1.6 : 1,
            ),
          ),
          child: Column(
            children: [
              // Column header
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 10, 6, 8),
                child: Row(
                  children: [
                    _statusIcon(),
                    const SizedBox(width: 7),
                    Expanded(
                      child: Row(
                        children: [
                          Flexible(
                            child: Text(
                              column.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w700,
                                color: Color(0xFF111827),
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            '${cards.length}',
                            style: const TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                              color: Color(0xFF9CA3AF),
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.add, size: 17, color: Color(0xFF6B7280)),
                      visualDensity: VisualDensity.compact,
                      tooltip: 'New task',
                      onPressed: onAddCard,
                    ),
                    PopupMenuButton<String>(
                      icon: const Icon(Icons.more_horiz, size: 17, color: Color(0xFF6B7280)),
                      tooltip: 'Lane options',
                      onSelected: (value) {
                        if (value == 'rename') onRenameColumn();
                        if (value == 'delete') onDeleteColumn();
                      },
                      itemBuilder: (_) => const [
                        PopupMenuItem(
                          value: 'rename',
                          child: Text('Rename lane'),
                        ),
                        PopupMenuItem(
                          value: 'delete',
                          child: Text('Delete lane'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              Expanded(
                child: cards.isEmpty
                    ? Padding(
                        padding: const EdgeInsets.fromLTRB(10, 4, 10, 10),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              width: double.infinity,
                              height: 76,
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.55),
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(
                                  color: isHovering
                                      ? const Color(0xFF6366F1)
                                      : const Color(0xFFD1D5DB),
                                ),
                              ),
                              alignment: Alignment.center,
                              child: const Text(
                                'Drop tasks here',
                                style: TextStyle(
                                  fontSize: 12.5,
                                  color: Color(0xFF9CA3AF),
                                ),
                              ),
                            ),
                            const SizedBox(height: 8),
                            TextButton.icon(
                              onPressed: onAddCard,
                              icon: const Icon(Icons.add, size: 16),
                              label: const Text('New task'),
                              style: TextButton.styleFrom(
                                foregroundColor: const Color(0xFF6B7280),
                              ),
                            ),
                          ],
                        ),
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.fromLTRB(8, 2, 8, 10),
                        itemCount: cards.length + 1,
                        separatorBuilder: (_, _) => const SizedBox(height: 8),
                        itemBuilder: (context, index) {
                          if (index == cards.length) {
                            return Align(
                              alignment: Alignment.centerLeft,
                              child: TextButton.icon(
                                onPressed: onAddCard,
                                icon: const Icon(Icons.add, size: 16),
                                label: const Text('New task'),
                                style: TextButton.styleFrom(
                                  foregroundColor: const Color(0xFF6B7280),
                                ),
                              ),
                            );
                          }
                          final card = cards[index];
                          return DragTarget<CardItem>(
                            onWillAcceptWithDetails: (details) =>
                                details.data.id != card.id,
                            onAcceptWithDetails: (details) {
                              onCardDropped(details.data, index);
                            },
                            builder: (context, innerCandidates, _) {
                              return Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  if (innerCandidates.isNotEmpty)
                                    Container(
                                      height: 3,
                                      margin: const EdgeInsets.only(bottom: 6),
                                      decoration: BoxDecoration(
                                        color: const Color(0xFF6366F1),
                                        borderRadius: BorderRadius.circular(2),
                                      ),
                                    ),
                                  CardTile(
                                    card: card,
                                    index: index,
                                    isSelected: card.id == selectedCardId,
                                    onTap: () => onCardTap(card),
                                  ),
                                ],
                              );
                            },
                          );
                        },
                      ),
              ),
            ],
          ),
        );
      },
    );
  }
}
