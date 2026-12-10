// Private dependency fields require public named parameters, so
// initializing formals cannot be used here.
// ignore_for_file: prefer_initializing_formals
import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:get/get.dart';

import '../../../../core/errors/failures.dart';
import '../../../../core/utils/app_logger.dart';
import '../../domain/entities/todo_entity.dart';
import '../../domain/usecases/create_todo.dart';
import '../../domain/usecases/get_todo_by_id.dart';
import '../../domain/usecases/update_todo.dart';
import '../states/todo_form_state.dart';

/// Shared ViewModel for the add and update todo screens. Instances are
/// route-scoped: the update binding injects the route id, the add binding
/// leaves it null. No [BuildContext] or widget types are retained.
class TodoFormViewModel extends GetxController {
  TodoFormViewModel({
    required CreateTodo createTodo,
    required UpdateTodo updateTodo,
    required GetTodoById getTodoById,
    String? todoId,
  }) : _createTodo = createTodo,
       _updateTodo = updateTodo,
       _getTodoById = getTodoById,
       _todoId = todoId;

  final CreateTodo _createTodo;
  final UpdateTodo _updateTodo;
  final GetTodoById _getTodoById;
  final String? _todoId;

  final Rx<TodoFormState> state = TodoFormState.initial().obs;

  /// Field controllers owned by this route-scoped controller so all UI
  /// remains stateless. Initialized empty; populated once when an existing
  /// record loads in update mode.
  final TextEditingController titleController = TextEditingController();
  final TextEditingController descriptionController = TextEditingController();

  /// Set when navigation may proceed despite unsaved changes (confirmed
  /// discard or successful submit). Read by `UnsavedChangesGuard`.
  final RxBool allowPop = false.obs;

  bool _disposed = false;

  bool get isUpdate => _todoId != null;

  @override
  void onInit() {
    super.onInit();
    final todoId = _todoId;
    if (todoId == null) {
      state.value = state.value.copyWith(status: TodoFormStatus.ready);
    } else {
      unawaited(_loadExisting(todoId));
    }
  }

  @override
  void onClose() {
    _disposed = true;
    titleController.dispose();
    descriptionController.dispose();
    allowPop.close();
    super.onClose();
  }

  Future<void> _loadExisting(String id) async {
    state.value = state.value.copyWith(
      status: TodoFormStatus.loading,
      clearSubmitError: true,
    );
    try {
      final todo = await _getTodoById(id);
      if (_disposed) return;
      // Populate the owned controllers once; users cannot have typed yet
      // because the form only renders after this load completes.
      titleController.text = todo.title;
      descriptionController.text = todo.description ?? '';
      state.value = TodoFormState.initial().copyWith(
        status: TodoFormStatus.ready,
        title: todo.title,
        description: todo.description ?? '',
        isCompleted: todo.isCompleted,
        original: todo,
      );
    } on Failure catch (failure) {
      if (_disposed) return;
      state.value = state.value.copyWith(
        status: TodoFormStatus.failure,
        submitErrorMessage: failure.message,
      );
    } catch (error) {
      logDiagnostic('TodoFormLoad', error: error);
      if (_disposed) return;
      state.value = state.value.copyWith(
        status: TodoFormStatus.failure,
        submitErrorMessage: 'Failed to load todo',
      );
    }
  }

  void updateTitle(String value) {
    if (_disposed || state.value.isSubmitting) return;
    state.value = state.value.copyWith(
      title: value,
      clearTitleError: true,
      clearSubmitError: true,
      status: TodoFormStatus.ready,
    );
  }

  void updateDescription(String value) {
    if (_disposed || state.value.isSubmitting) return;
    state.value = state.value.copyWith(
      description: value,
      clearDescriptionError: true,
      clearSubmitError: true,
      status: TodoFormStatus.ready,
    );
  }

  void setCompleted(bool value) {
    if (_disposed || state.value.isSubmitting) return;
    state.value = state.value.copyWith(
      isCompleted: value,
      clearSubmitError: true,
      status: TodoFormStatus.ready,
    );
  }

  /// Validates and submits the form. Returns `true` on success (including
  /// no-op updates, which skip persistence in the domain layer). Returns
  /// `false` on validation or persistence failure; details are exposed via
  /// [TodoFormState] field errors and [TodoFormState.submitErrorMessage].
  Future<bool> submit() async {
    final current = state.value;
    if (_disposed ||
        current.isSubmitting ||
        current.status == TodoFormStatus.loading) {
      return false;
    }

    final errors = current.validate();
    if (errors.title != null || errors.description != null) {
      state.value = current.copyWith(
        titleError: errors.title,
        descriptionError: errors.description,
        status: TodoFormStatus.ready,
      );
      return false;
    }

    // Unchanged update submissions are a successful no-op.
    if (current.isUpdate && !current.isDirty) {
      state.value = current.copyWith(
        status: TodoFormStatus.success,
        clearSubmitError: true,
      );
      return true;
    }

    state.value = current.copyWith(
      status: TodoFormStatus.submitting,
      clearSubmitError: true,
      clearTitleError: true,
      clearDescriptionError: true,
    );

    try {
      if (current.isUpdate) {
        // Send only fields the user actually changed relative to the
        // loaded snapshot. Untouched fields are left unset so a stale
        // form cannot overwrite newer persisted values written through
        // other paths (e.g. the list completion toggle) while this
        // form was open. Same-field conflicts resolve last-write-wins:
        // the submitted value is the intentional user edit.
        final original = current.original!;
        await _updateTodo(
          id: original.id,
          title: current.normalizedTitle == original.title
              ? null
              : current.title,
          description: current.normalizedDescription == original.description
              ? todoFieldUnset
              : current.normalizedDescription,
          isCompleted: current.isCompleted == original.isCompleted
              ? null
              : current.isCompleted,
        );
      } else {
        await _createTodo(
          title: current.title,
          description: current.description,
        );
      }
      if (_disposed) return true;
      state.value = state.value.copyWith(status: TodoFormStatus.success);
      return true;
    } on Failure catch (failure) {
      if (!_disposed) {
        state.value = state.value.copyWith(
          status: TodoFormStatus.failure,
          submitErrorMessage: failure.message,
        );
      }
      return false;
    } catch (error) {
      logDiagnostic('TodoFormSubmit', error: error);
      if (!_disposed) {
        state.value = state.value.copyWith(
          status: TodoFormStatus.failure,
          submitErrorMessage: 'Failed to save todo',
        );
      }
      return false;
    }
  }
}
