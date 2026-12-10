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
/// Owns its [TextEditingController]s and syncs them once per loaded record.
class TodoForm extends StatefulWidget {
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

  @override
  State<TodoForm> createState() => _TodoFormState();
}

class _TodoFormState extends State<TodoForm> {
  late final TextEditingController _titleController;
  late final TextEditingController _descriptionController;
  late final Worker _stateWorker;
  Object? _syncedOriginal;

  TodoFormViewModel get _vm => widget.viewModel;

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController();
    _descriptionController = TextEditingController();
    _stateWorker = ever<TodoFormState>(_vm.state, _syncLoadedRecord);
    // The form may mount after the record already loaded (update mode
    // shows a loading state first), so sync the current value too.
    _syncLoadedRecord(_vm.state.value);
  }

  /// Populates the fields once per persisted record so async update-mode
  /// loads land in the controllers without overwriting user input.
  void _syncLoadedRecord(TodoFormState state) {
    final original = state.original;
    if (original == null || identical(original, _syncedOriginal)) return;
    _syncedOriginal = original;
    _titleController.text = original.title;
    _descriptionController.text = original.description ?? '';
  }

  @override
  void dispose() {
    _stateWorker.dispose();
    _titleController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final success = await _vm.submit();
    if (success && mounted) widget.onSuccess();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Obx(() {
      final state = _vm.state.value;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppTextField(
            controller: _titleController,
            label: 'Title',
            hint: 'What needs to be done?',
            autofocus: true,
            enabled:
                !state.isSubmitting && state.status != TodoFormStatus.loading,
            errorText: state.titleError,
            onChanged: _vm.updateTitle,
          ),
          _CharacterCounter(
            length: state.title.characters.length,
            max: TodoLimits.titleMaxLength,
            overLimit: state.titleError != null,
          ),
          const SizedBox(height: AppSpacing.md),
          AppTextField(
            controller: _descriptionController,
            label: 'Description',
            hint: 'Add details (optional)',
            maxLines: 4,
            enabled:
                !state.isSubmitting && state.status != TodoFormStatus.loading,
            errorText: state.descriptionError,
            onChanged: _vm.updateDescription,
          ),
          _CharacterCounter(
            length: state.description.characters.length,
            max: TodoLimits.descriptionMaxLength,
            overLimit: state.descriptionError != null,
          ),
          if (widget.showCompletion) ...[
            const SizedBox(height: AppSpacing.sm),
            CheckboxListTile(
              value: state.isCompleted,
              onChanged: state.isSubmitting
                  ? null
                  : (value) => _vm.setCompleted(value ?? false),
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
            label: widget.submitLabel,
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
