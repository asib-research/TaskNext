import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../../core/responsive/responsive_utils.dart';
import '../../../../../core/theme/app_tokens.dart';
import '../../../../../core/widgets/app_confirmation_dialog.dart';
import '../../../../../core/widgets/app_error_state.dart';
import '../../../../../core/widgets/app_loading_indicator.dart';
import '../../states/todo_form_state.dart';
import '../../viewmodels/todo_form_viewmodel.dart';
import '../../widgets/todo_form.dart';

/// Edit screen. Route-scoped [TodoFormViewModel] in update mode, isolated
/// from the add screen's instance.
class UpdateTodoView extends StatefulWidget {
  const UpdateTodoView({super.key});

  @override
  State<UpdateTodoView> createState() => _UpdateTodoViewState();
}

class _UpdateTodoViewState extends State<UpdateTodoView> {
  late final TodoFormViewModel _vm;
  bool _allowPop = false;

  @override
  void initState() {
    super.initState();
    _vm = Get.find<TodoFormViewModel>();
  }

  /// PopScope rebuilds on the next frame; defer navigation until `canPop`
  /// reflects [_allowPop].
  void _popRoute() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) Get.back();
    });
  }

  Future<void> _onPopAttempt(bool didPop) async {
    if (didPop || _allowPop) return;
    if (!_vm.state.value.isDirty) {
      setState(() => _allowPop = true);
      _popRoute();
      return;
    }
    final discard = await showAppConfirmationDialog(
      context,
      title: 'Discard changes?',
      message: 'You have unsaved changes that will be lost.',
      confirmLabel: 'Discard',
      isDestructive: true,
    );
    if (discard && mounted) {
      setState(() => _allowPop = true);
      _popRoute();
    }
  }

  void _onSubmitSuccess() {
    setState(() => _allowPop = true);
    _popRoute();
  }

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
                final state = _vm.state.value;
                // Missing/invalid record: nothing editable to protect.
                if (_vm.isUpdate &&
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
                return PopScope(
                  canPop: _allowPop || !state.isDirty,
                  onPopInvokedWithResult: (didPop, _) => _onPopAttempt(didPop),
                  child: TodoForm(
                    viewModel: _vm,
                    submitLabel: 'Save changes',
                    showCompletion: true,
                    onSuccess: _onSubmitSuccess,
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
