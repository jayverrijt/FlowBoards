import 'package:flutter/material.dart';

import '../../models/card_item.dart';
import '../../theme/app_theme.dart';
import 'user_avatar.dart';

class CardTile extends StatelessWidget {
  const CardTile({
    super.key,
    required this.card,
    required this.index,
    required this.isSelected,
    required this.onTap,
  });

  final CardItem card;
  final int index;
  final bool isSelected;
  final VoidCallback onTap;

  ({IconData icon, Color color}) _typeBadge(CardType type) {
    return switch (type) {
      CardType.story => (
          icon: Icons.bookmark_rounded,
          color: const Color(0xFF16A34A),
        ),
      CardType.bug => (
          icon: Icons.bug_report_rounded,
          color: const Color(0xFFDC2626),
        ),
      CardType.task => (
          icon: Icons.check_box_rounded,
          color: const Color(0xFF2563EB),
        ),
      CardType.improvement => (
          icon: Icons.trending_up_rounded,
          color: const Color(0xFF7C3AED),
        ),
      CardType.epic => (
          icon: Icons.bolt_rounded,
          color: const Color(0xFFD97706),
        ),
    };
  }

  @override
  Widget build(BuildContext context) {
    final keyText = card.displayKey(index);
    final priorityColor = AppTheme.priorityColor(card.priority);
    final typeBadge = _typeBadge(card.itemType);

    final content = InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 120),
        padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: isSelected
                ? const Color(0xFF6366F1)
                : const Color(0xFFE5E7EB),
            width: isSelected ? 1.6 : 1,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.03),
              blurRadius: 4,
              offset: const Offset(0, 1),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Key row: Type icon + FLOW-1 + Story Points badge
            Row(
              children: [
                Tooltip(
                  message: card.itemType.label,
                  child: Icon(
                    typeBadge.icon,
                    size: 14,
                    color: typeBadge.color,
                  ),
                ),
                const SizedBox(width: 5),
                Text(
                  keyText,
                  style: const TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w500,
                    color: Color(0xFF6B7280),
                  ),
                ),
                const Spacer(),
                if (card.storyPoints != null)
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 6, vertical: 1.5),
                    decoration: BoxDecoration(
                      color: const Color(0xFFEEF2FF),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      '${card.storyPoints} pts',
                      style: const TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF4F46E5),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 5),
            Text(
              card.title,
              style: const TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w600,
                color: Color(0xFF111827),
                height: 1.3,
              ),
            ),
            const SizedBox(height: 9),
            // Priority signal bars + subtask count + label pills + assignees
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Expanded(
                  child: Wrap(
                    spacing: 6,
                    runSpacing: 5,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Tooltip(
                        message: 'Priority: ${card.priority.label}',
                        child: Icon(
                          Icons.signal_cellular_alt_rounded,
                          size: 14,
                          color: priorityColor,
                        ),
                      ),
                      if (card.subtasks.isNotEmpty)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: card.completedSubtasks == card.subtasks.length
                                ? const Color(0xFFDCFCE7)
                                : const Color(0xFFF3F4F6),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.checklist_rounded,
                                size: 11,
                                color: card.completedSubtasks ==
                                        card.subtasks.length
                                    ? const Color(0xFF16A34A)
                                    : const Color(0xFF4B5563),
                              ),
                              const SizedBox(width: 4),
                              Text(
                                '${card.completedSubtasks}/${card.subtasks.length}',
                                style: TextStyle(
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w600,
                                  color: card.completedSubtasks ==
                                          card.subtasks.length
                                      ? const Color(0xFF16A34A)
                                      : const Color(0xFF374151),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ...card.labels.map((label) {
                        final dotColor = AppTheme.labelColor(label);
                        return Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 2.5,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF3F4F6),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                width: 6,
                                height: 6,
                                decoration: BoxDecoration(
                                  color: dotColor,
                                  shape: BoxShape.circle,
                                ),
                              ),
                              const SizedBox(width: 5),
                              Text(
                                label,
                                style: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w500,
                                  color: Color(0xFF374151),
                                ),
                              ),
                            ],
                          ),
                        );
                      }),
                    ],
                  ),
                ),
                if (card.assignees.isNotEmpty) ...[
                  const SizedBox(width: 6),
                  AvatarStack(users: card.assignees, size: 22),
                ],
              ],
            ),
          ],
        ),
      ),
    );

    return Draggable<CardItem>(
      data: card,
      maxSimultaneousDrags: 1,
      feedback: Material(
        color: Colors.transparent,
        child: SizedBox(
          width: 265,
          child: Opacity(opacity: 0.94, child: content),
        ),
      ),
      childWhenDragging: Opacity(opacity: 0.3, child: content),
      child: content,
    );
  }
}
