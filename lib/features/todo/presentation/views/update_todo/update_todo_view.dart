import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../../core/responsive/responsive_utils.dart';
import '../../../../../core/theme/app_tokens.dart';
import '../../../../../core/widgets/app_error_state.dart';
import '../../../../../core/widgets/app_loading_indicator.dart';
import '../../states/todo_form_state.dart';
import '../../viewmodels/todo_form_viewmodel.dart';
import '../../widgets/todo_form.dart';
import '../../widgets/unsaved_changes_guard.dart';

/// Edit screen. Stateless — an isolated route-scoped
/// [TodoFormViewModel] in update mode owns all mutable state via GetX.
class UpdateTodoView extends GetView<TodoFormViewModel> {
  const UpdateTodoView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Edit task')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: EdgeInsets.only(
            left: context.horizontalPadding,
            right: context.horizontalPadding,
            top: AppSpacing.md,
            bottom: MediaQuery.viewInsetsOf(context).bottom + AppSpacing.xl,
          ),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                maxWidth: AppSizes.formMaxWidth,
              ),
              child: Obx(() {
                final state = controller.state.value;
                // Missing/invalid record: nothing editable to protect.
                if (controller.isUpdate &&
                    state.status == TodoFormStatus.failure &&
                    state.original == null) {
                  return AppErrorState(
                    title: 'Task unavailable',
                    message: state.submitErrorMessage ?? 'Task not found',
                  );
                }
                if (state.status == TodoFormStatus.loading) {
                  return const AppLoadingIndicator();
                }
                return UnsavedChangesGuard(
                  viewModel: controller,
                  child: TodoForm(
                    viewModel: controller,
                    submitLabel: 'Save changes',
                    showCompletion: true,
                    onSuccess: () => closeFormRoute(controller),
                  ),
                );
              }),
            ),
          ),
        ),
      ),
    );
  }
}
