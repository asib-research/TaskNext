import 'package:flutter/material.dart';

import 'app_breakpoints.dart';

extension ResponsiveContext on BuildContext {
  AppScreenClass get screenClass =>
      AppBreakpoints.of(MediaQuery.sizeOf(this).width);

  bool get isCompact => screenClass == AppScreenClass.compact;
  bool get isMedium => screenClass == AppScreenClass.medium;
  bool get isExpanded => screenClass == AppScreenClass.expanded;

  double get horizontalPadding => switch (screenClass) {
    AppScreenClass.compact => 16,
    AppScreenClass.medium => 24,
    AppScreenClass.expanded => 32,
  };

  double get contentMaxWidth => isExpanded ? 840 : double.infinity;

  double get formMaxWidth => 560;
}
