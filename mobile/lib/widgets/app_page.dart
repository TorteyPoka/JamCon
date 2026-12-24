import 'package:flutter/material.dart';

import '../app/theme/app_spacing.dart';
import 'responsive.dart';

/// The frame of a screen: a fixed [header], a scrolling [child] and an
/// optional [bottomBar]. Content is centred on wide windows.
class AppPage extends StatelessWidget {
  const AppPage({
    super.key,
    this.header,
    required this.child,
    this.bottomBar,
    this.padding = const EdgeInsets.all(16),
    this.maxWidth = AppBreakpoints.contentWidth,
    this.behindStatusBar = false,
    this.onRefresh,
  });

  final Widget? header;
  final Widget child;
  final Widget? bottomBar;
  final EdgeInsets padding;
  final double maxWidth;

  /// Lets a cover photo reach the top edge of the screen.
  final bool behindStatusBar;
  final RefreshCallback? onRefresh;

  @override
  Widget build(BuildContext context) {
    // The bottom bar, or the tab bar around this page, already covers it.
    final inset = bottomBar == null ? MediaQuery.paddingOf(context).bottom : 0;
    Widget body = SingleChildScrollView(
      physics: onRefresh == null ? null : const AlwaysScrollableScrollPhysics(),
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      padding: EdgeInsets.only(bottom: inset.toDouble()),
      child: ContentWidth(
        maxWidth: maxWidth,
        child: Padding(padding: padding, child: child),
      ),
    );
    if (onRefresh != null) {
      body = RefreshIndicator(onRefresh: onRefresh!, child: body);
    }
    return Scaffold(
      bottomNavigationBar: bottomBar,
      body: SafeArea(
        top: !behindStatusBar,
        bottom: false,
        child: Column(
          children: [
            if (header != null)
              ContentWidth(maxWidth: maxWidth, child: header!),
            Expanded(child: body),
          ],
        ),
      ),
    );
  }
}
