import 'package:flutter/material.dart';

class AppLoadingIndicator extends StatelessWidget {
  const AppLoadingIndicator({this.semanticsLabel = 'Loading', super.key});

  final String semanticsLabel;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: semanticsLabel,
      child: const Center(child: CircularProgressIndicator()),
    );
  }
}
