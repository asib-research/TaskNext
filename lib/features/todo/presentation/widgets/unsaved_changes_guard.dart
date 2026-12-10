import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../core/widgets/app_confirmation_dialog.dart';
import '../viewmodels/todo_form_viewmodel.dart';

/// Allows route navigation once [TodoFormViewModel.allowPop] is set,
/// deferred one frame so `PopScope.canPop` observes the rebuilt value.
Future<void> closeFormRoute(TodoFormViewModel viewModel) async {
  viewModel.allowPop.value = true;
  await WidgetsBinding.instance.endOfFrame;
  Get.back();
}

/// Stateless unsaved-change guard for the todo form routes. Intercepts
/// back navigation (app bar, system back, `Get.back`) while the form is
/// dirty and offers a discard confirmation.
class UnsavedChangesGuard extends StatelessWidget {
  const UnsavedChangesGuard({
    required this.viewModel,
    required this.child,
    super.key,
  });

  final TodoFormViewModel viewModel;
  final Widget child;

  Future<void> _onPopAttempt(BuildContext context, bool didPop) async {
    if (didPop || viewModel.allowPop.value) return;
    if (!viewModel.state.value.isDirty) {
      await closeFormRoute(viewModel);
      return;
    }
    final discard = await showAppConfirmationDialog(
      context,
      title: 'Discard changes?',
      message: 'You have unsaved changes that will be lost.',
      confirmLabel: 'Discard',
      isDestructive: true,
    );
    if (discard && context.mounted) {
      await closeFormRoute(viewModel);
    }
  }

  @override
  Widget build(BuildContext context) {
    final vm = viewModel;
    return Obx(
      () => PopScope(
        canPop: vm.allowPop.value || !vm.state.value.isDirty,
        onPopInvokedWithResult: (didPop, _) => _onPopAttempt(context, didPop),
        child: child,
      ),
    );
  }
}
