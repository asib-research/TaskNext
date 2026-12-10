import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../../core/constants/app_constants.dart';
import '../../../../../core/responsive/responsive_layout.dart';
import '../../../../../core/theme/app_tokens.dart';
import '../../../../../core/widgets/app_confirmation_dialog.dart';
import '../../../../../core/widgets/app_empty_state.dart';
import '../../../../../core/widgets/app_error_state.dart';
import '../../../../../core/widgets/app_loading_indicator.dart';
import '../../../../../core/widgets/app_snack_bar.dart';
import '../../../../../app/routes/app_routes.dart';
import '../../../domain/entities/todo_entity.dart';
import '../../states/todo_list_state.dart';
import '../../viewmodels/todo_list_viewmodel.dart';
import '../../widgets/todo_card.dart';

/// Primary screen: the persisted todo list with add/edit/delete/toggle.
class TodoListView extends GetView<TodoListViewModel> {
  const TodoListView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text(AppConstants.appName)),
      floatingActionButton: FloatingActionButton(
        tooltip: 'Add task',
        onPressed: () => Get.toNamed(AppRoutes.addTodo),
        child: const Icon(Icons.add),
      ),
      body: Obx(() {
        final state = controller.state.value;
        return switch (state.status) {
          TodoListStatus.initial ||
          TodoListStatus.loading => const AppLoadingIndicator(),
          TodoListStatus.error => AppErrorState(
            message: state.errorMessage ?? 'Failed to load todos',
            onRetry: controller.retry,
          ),
          TodoListStatus.ready when state.isEmpty => AppEmptyState(
            icon: Icons.check_circle_outline,
            title: 'No tasks yet',
            message: 'Add your first task to get started.',
            actionLabel: 'Add task',
            onAction: () => Get.toNamed(AppRoutes.addTodo),
          ),
          TodoListStatus.ready => ResponsiveContainer(
            padding: EdgeInsets.zero,
            child: ListView.separated(
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
              itemCount: state.todos.length,
              separatorBuilder: (_, _) => const SizedBox.shrink(),
              itemBuilder: (context, index) {
                final todo = state.todos[index];
                return TodoCard(
                  key: ValueKey(todo.id),
                  todo: todo,
                  isPending: state.isPending(todo.id),
                  onToggle: (_) => _toggle(context, todo),
                  onEdit: () => Get.toNamed(AppRoutes.updateTodoPath(todo.id)),
                  onDelete: () => _confirmDelete(context, todo.id),
                );
              },
            ),
          ),
        };
      }),
    );
  }

  Future<void> _toggle(BuildContext context, TodoEntity todo) async {
    final ok = await controller.toggleCompletion(todo);
    if (!ok && context.mounted) {
      showAppSnackBar(
        context,
        controller.state.value.operationErrorMessage ?? 'Operation failed',
        isError: true,
      );
    }
  }

  Future<void> _confirmDelete(BuildContext context, String id) async {
    final confirmed = await showAppConfirmationDialog(
      context,
      title: 'Delete task',
      message: 'This task will be permanently deleted.',
      confirmLabel: 'Delete',
      isDestructive: true,
    );
    if (!confirmed || !context.mounted) return;
    final ok = await controller.deleteTodo(id);
    if (!ok && context.mounted) {
      showAppSnackBar(
        context,
        controller.state.value.operationErrorMessage ?? 'Delete failed',
        isError: true,
      );
    }
  }
}
