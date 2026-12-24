import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

extension BackNavigation on BuildContext {
  /// Goes back, or to [fallback] when this screen was opened directly.
  void popOr(String fallback) => canPop() ? pop() : go(fallback);
}
