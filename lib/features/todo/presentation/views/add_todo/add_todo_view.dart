import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../../core/responsive/responsive_utils.dart';
import '../../../../../core/theme/app_tokens.dart';
import '../../viewmodels/todo_form_viewmodel.dart';
import '../../widgets/todo_form.dart';
import '../../widgets/unsaved_changes_guard.dart';

/// Create screen. Stateless — the route-scoped [TodoFormViewModel] in add
/// mode owns all mutable state via GetX.
class AddTodoView extends GetView<TodoFormViewModel> {
  const AddTodoView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('New task')),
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
              child: UnsavedChangesGuard(
                viewModel: controller,
                child: TodoForm(
                  viewModel: controller,
                  submitLabel: 'Create task',
                  onSuccess: () => closeFormRoute(controller),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
