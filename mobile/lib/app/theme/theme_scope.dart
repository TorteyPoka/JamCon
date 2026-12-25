import 'package:flutter/material.dart';

import '../../services/appearance_service.dart';
import 'app_colors.dart';
import 'app_theme.dart';

/// Turns the chosen appearance into the colours of [AppColors] and builds the
/// app again when it changes, without losing what is open.
class ThemeScope extends StatefulWidget {
  const ThemeScope({super.key, required this.builder});

  final Widget Function(BuildContext context, ThemeData theme) builder;

  @override
  State<ThemeScope> createState() => _ThemeScopeState();
}

class _ThemeScopeState extends State<ThemeScope> with WidgetsBindingObserver {
  final _appearance = AppearanceService.instance;
  late ThemeData _theme;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _appearance.addListener(_update);
    AppColors.palette = _chosen;
    _theme = AppTheme.current();
  }

  @override
  void dispose() {
    _appearance.removeListener(_update);
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangePlatformBrightness() => _update();

  AppPalette get _chosen {
    final brightness = switch (_appearance.value) {
      ThemeMode.dark => Brightness.dark,
      ThemeMode.light => Brightness.light,
      ThemeMode.system =>
        WidgetsBinding.instance.platformDispatcher.platformBrightness,
    };
    return brightness == Brightness.dark ? AppPalette.dark : AppPalette.light;
  }

  void _update() {
    if (AppColors.palette == _chosen) return;
    AppColors.palette = _chosen;
    setState(() => _theme = AppTheme.current());
    // The colours are not looked up through the context, so widgets that did
    // not change have to be told.
    void refresh(Element element) {
      element
        ..markNeedsBuild()
        ..renderObject?.markNeedsPaint()
        ..visitChildren(refresh);
    }

    context.visitChildElements(refresh);
  }

  @override
  Widget build(BuildContext context) => widget.builder(context, _theme);
}
