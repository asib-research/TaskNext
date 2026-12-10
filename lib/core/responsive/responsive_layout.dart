import 'package:flutter/material.dart';

import '../theme/app_tokens.dart';
import 'responsive_utils.dart';

class ResponsiveContainer extends StatelessWidget {
  const ResponsiveContainer({
    required this.child,
    this.maxWidth,
    this.padding,
    super.key,
  });

  final Widget child;
  final double? maxWidth;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) {
    final horizontal = context.horizontalPadding;
    return SafeArea(
      child: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: maxWidth ?? context.contentMaxWidth,
          ),
          child: Padding(
            padding:
                padding ??
                EdgeInsets.symmetric(
                  horizontal: horizontal,
                  vertical: AppSpacing.md,
                ),
            child: child,
          ),
        ),
      ),
    );
  }
}
