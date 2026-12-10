import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../core/theme/app_tokens.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../domain/todo_validation.dart';
import '../states/todo_form_state.dart';
import '../viewmodels/todo_form_viewmodel.dart';

/// Shared add/edit form: title, description, optional completion control,
/// character counters, validation feedback, and the submit action.
/// Stateless — field controllers and all mutable state live in the
/// route-scoped [TodoFormViewModel].
class TodoForm extends StatelessWidget {
  const TodoForm({
    required this.viewModel,
    required this.submitLabel,
    required this.onSuccess,
    this.showCompletion = false,
    super.key,
  });

  final TodoFormViewModel viewModel;
  final String submitLabel;
  final VoidCallback onSuccess;
  final bool showCompletion;

  Future<void> _submit() async {
    final success = await viewModel.submit();
    if (success) onSuccess();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final vm = viewModel;
    return Obx(() {
      final state = vm.state.value;
      final fieldsEnabled =
          !state.isSubmitting && state.status != TodoFormStatus.loading;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppTextField(
            controller: vm.titleController,
            label: 'Title',
            hint: 'What needs to be done?',
            autofocus: true,
            enabled: fieldsEnabled,
            errorText: state.titleError,
            onChanged: vm.updateTitle,
          ),
          _CharacterCounter(
            length: state.title.characters.length,
            max: TodoLimits.titleMaxLength,
            overLimit: state.titleError != null,
          ),
          const SizedBox(height: AppSpacing.md),
          AppTextField(
            controller: vm.descriptionController,
            label: 'Description',
            hint: 'Add details (optional)',
            maxLines: 4,
            enabled: fieldsEnabled,
            errorText: state.descriptionError,
            onChanged: vm.updateDescription,
          ),
          _CharacterCounter(
            length: state.description.characters.length,
            max: TodoLimits.descriptionMaxLength,
            overLimit: state.descriptionError != null,
          ),
          if (showCompletion) ...[
            const SizedBox(height: AppSpacing.sm),
            CheckboxListTile(
              value: state.isCompleted,
              onChanged: state.isSubmitting
                  ? null
                  : (value) => vm.setCompleted(value ?? false),
              title: Text('Completed', style: theme.textTheme.bodyLarge),
              contentPadding: EdgeInsets.zero,
              controlAffinity: ListTileControlAffinity.leading,
            ),
          ],
          if (state.submitErrorMessage != null) ...[
            const SizedBox(height: AppSpacing.md),
            Semantics(
              liveRegion: true,
              child: Text(
                state.submitErrorMessage!,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.error,
                ),
              ),
            ),
          ],
          const SizedBox(height: AppSpacing.lg),
          AppButton(
            label: submitLabel,
            isLoading: state.isSubmitting,
            onPressed:
                state.isSubmitting || state.status == TodoFormStatus.loading
                ? null
                : _submit,
          ),
        ],
      );
    });
  }
}

class _CharacterCounter extends StatelessWidget {
  const _CharacterCounter({
    required this.length,
    required this.max,
    required this.overLimit,
  });

  final int length;
  final int max;
  final bool overLimit;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Align(
      alignment: Alignment.centerRight,
      child: Padding(
        padding: const EdgeInsets.only(top: AppSpacing.xs),
        child: Text(
          '$length/$max',
          style: theme.textTheme.bodySmall?.copyWith(
            color: overLimit
                ? theme.colorScheme.error
                : theme.colorScheme.onSurfaceVariant,
          ),
        ),
      ),
    );
  }
}
