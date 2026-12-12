import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../../models/action_item.dart';
import '../../theme/voicedrop_theme.dart';

class ActionItemCard extends StatelessWidget {
  const ActionItemCard({
    super.key,
    required this.item,
    required this.onToggleDone,
    required this.onTapEdit,
    required this.onDismissComplete,
    required this.onDismissDelete,
  });

  final ActionItem item;
  final VoidCallback onToggleDone;
  final VoidCallback onTapEdit;
  final VoidCallback onDismissComplete;
  final VoidCallback onDismissDelete;

  @override
  Widget build(BuildContext context) {
    final palette = VoiceDropTheme.of(context);
    final textTheme = Theme.of(context).textTheme;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 5),
      child: Dismissible(
        key: ValueKey('dismiss_${item.id}'),
        direction: DismissDirection.horizontal,
        confirmDismiss: (direction) async {
          if (direction == DismissDirection.startToEnd) {
            onDismissComplete();
            return false; // Toggle state smoothly in place instead of removing.
          }
          return true;
        },
        onDismissed: (_) => onDismissDelete(),
        background: _SwipeTrack(
          alignment: Alignment.centerLeft,
          color: palette.success.withValues(alpha: 0.16),
          iconColor: palette.success,
          icon: item.isDone
              ? CupertinoIcons.arrow_uturn_left_circle_fill
              : CupertinoIcons.checkmark_circle_fill,
          label: item.isDone ? 'Reopen' : 'Done',
        ),
        secondaryBackground: _SwipeTrack(
          alignment: Alignment.centerRight,
          color: palette.accent.withValues(alpha: 0.16),
          iconColor: palette.accent,
          icon: CupertinoIcons.trash_fill,
          label: 'Delete',
        ),
        child: Material(
          color: palette.surface,
          borderRadius: BorderRadius.circular(18),
          child: InkWell(
            onTap: onTapEdit,
            borderRadius: BorderRadius.circular(18),
            child: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: palette.hairline, width: 0.8),
              ),
              padding: const EdgeInsets.fromLTRB(6, 10, 14, 10),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Semantics(
                    button: true,
                    checked: item.isDone,
                    label: item.isDone
                        ? 'Mark ${item.title} incomplete'
                        : 'Complete ${item.title}',
                    child: InkResponse(
                      onTap: onToggleDone,
                      radius: 24,
                      child: SizedBox(
                        width: 48,
                        height: 48,
                        child: Center(
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 200),
                            curve: Curves.easeOutCubic,
                            width: 24,
                            height: 24,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: item.isDone
                                  ? palette.success
                                  : Colors.transparent,
                              border: Border.all(
                                color: item.isDone
                                    ? palette.success
                                    : _borderColorForPriority(palette),
                                width: item.priority == TaskPriority.high &&
                                        !item.isDone
                                    ? 2.2
                                    : 1.6,
                              ),
                            ),
                            child: item.isDone
                                ? const Icon(
                                    CupertinoIcons.check_mark,
                                    size: 14,
                                    color: Colors.white,
                                  )
                                : null,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.only(top: 10, bottom: 4),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            item.title,
                            style: textTheme.bodyLarge?.copyWith(
                              color: item.isDone
                                  ? palette.tertiaryLabel
                                  : palette.label,
                              decoration: item.isDone
                                  ? TextDecoration.lineThrough
                                  : TextDecoration.none,
                              decorationColor: palette.tertiaryLabel,
                            ),
                          ),
                          if (_hasMetadata) ...[
                            const SizedBox(height: 8),
                            Wrap(
                              spacing: 6,
                              runSpacing: 6,
                              children: [
                                if (item.priority == TaskPriority.high &&
                                    !item.isDone)
                                  _MetaPill(
                                    icon: CupertinoIcons.flame_fill,
                                    label: 'Urgent',
                                    background:
                                        palette.warning.withValues(alpha: 0.14),
                                    foreground: palette.warning,
                                  ),
                                if (item.dueLabel != null)
                                  _MetaPill(
                                    icon: item.scheduledAt != null && !item.isDone
                                        ? CupertinoIcons.bell_fill
                                        : CupertinoIcons.clock,
                                    label: item.dueLabel!,
                                    background: palette.elevatedSurface,
                                    foreground: item.scheduledAt != null &&
                                            !item.isDone
                                        ? palette.label
                                        : palette.secondaryLabel,
                                  ),
                                if (item.tag != null)
                                  _MetaPill(
                                    label: '#${item.tag}',
                                    background: palette.tagFill,
                                    foreground: palette.tagText,
                                  ),
                                if (item.parsedByAi)
                                  _MetaPill(
                                    icon: CupertinoIcons.sparkles,
                                    label: 'AI',
                                    background: palette.accentSoft,
                                    foreground: palette.accent,
                                  ),
                              ],
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  bool get _hasMetadata =>
      (item.priority == TaskPriority.high && !item.isDone) ||
      item.dueLabel != null ||
      item.tag != null ||
      item.parsedByAi;

  Color _borderColorForPriority(VoiceDropPalette palette) {
    return switch (item.priority) {
      TaskPriority.high => palette.warning,
      TaskPriority.normal => palette.tertiaryLabel,
      TaskPriority.low => palette.hairline,
    };
  }
}

class _SwipeTrack extends StatelessWidget {
  const _SwipeTrack({
    required this.alignment,
    required this.color,
    required this.iconColor,
    required this.icon,
    required this.label,
  });

  final Alignment alignment;
  final Color color;
  final Color iconColor;
  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    final isLeft = alignment == Alignment.centerLeft;
    return Container(
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(18),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 20),
      alignment: alignment,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (!isLeft) ...[
            Text(
              label,
              style: TextStyle(
                color: iconColor,
                fontWeight: FontWeight.w600,
                fontSize: 13,
              ),
            ),
            const SizedBox(width: 8),
          ],
          Icon(icon, color: iconColor, size: 22),
          if (isLeft) ...[
            const SizedBox(width: 8),
            Text(
              label,
              style: TextStyle(
                color: iconColor,
                fontWeight: FontWeight.w600,
                fontSize: 13,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _MetaPill extends StatelessWidget {
  const _MetaPill({
    this.icon,
    required this.label,
    required this.background,
    required this.foreground,
  });

  final IconData? icon;
  final String label;
  final Color background;
  final Color foreground;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 11, color: foreground),
            const SizedBox(width: 4),
          ],
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: foreground,
              letterSpacing: -0.1,
            ),
          ),
        ],
      ),
    );
  }
}
