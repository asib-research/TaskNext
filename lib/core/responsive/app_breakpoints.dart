enum AppScreenClass { compact, medium, expanded }

abstract final class AppBreakpoints {
  static const double compactMax = 600;
  static const double mediumMax = 840;

  static AppScreenClass of(double width) {
    if (width < compactMax) return AppScreenClass.compact;
    if (width < mediumMax) return AppScreenClass.medium;
    return AppScreenClass.expanded;
  }
}
