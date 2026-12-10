import 'package:flutter/material.dart';

import '../../../../core/theme/app_tokens.dart';
import '../../domain/entities/todo_entity.dart';

/// A single todo row: accessible completion checkbox, title/description,
/// and edit/delete actions. Completion styling uses color plus strikethrough
/// so state is not communicated by color alone.
class TodoCard extends StatelessWidget {
  const TodoCard({
    required this.todo,
    required this.isPending,
    required this.onToggle,
    required this.onEdit,
    required this.onDelete,
    super.key,
  });

  final TodoEntity todo;
  final bool isPending;
  final ValueChanged<bool> onToggle;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Card(
      margin: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.xs,
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.sm,
          vertical: AppSpacing.xs,
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Semantics(
              checked: todo.isCompleted,
              label: todo.isCompleted
                  ? 'Mark "${todo.title}" as not completed'
                  : 'Mark "${todo.title}" as completed',
              child: SizedBox(
                width: AppSizes.minTouchTarget,
                height: AppSizes.minTouchTarget,
                child: Checkbox(
                  value: todo.isCompleted,
                  onChanged: isPending
                      ? null
                      : (value) => onToggle(value ?? false),
                ),
              ),
            ),
            Expanded(
              child: InkWell(
                onTap: isPending ? null : onEdit,
                borderRadius: BorderRadius.circular(AppRadius.md),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        todo.title,
                        style: theme.textTheme.titleSmall?.copyWith(
                          decoration: todo.isCompleted
                              ? TextDecoration.lineThrough
                              : null,
                          color: todo.isCompleted
                              ? colors.onSurfaceVariant
                              : colors.onSurface,
                        ),
                      ),
                      if (todo.description != null) ...[
                        const SizedBox(height: AppSpacing.xs),
                        Text(
                          todo.description!,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: colors.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
            IconButton(
              tooltip: 'Edit "${todo.title}"',
              icon: const Icon(Icons.edit_outlined),
              onPressed: isPending ? null : onEdit,
            ),
            IconButton(
              tooltip: 'Delete "${todo.title}"',
              icon: Icon(Icons.delete_outline, color: colors.error),
              onPressed: isPending ? null : onDelete,
            ),
          ],
        ),
      ),
    );
  }
}
