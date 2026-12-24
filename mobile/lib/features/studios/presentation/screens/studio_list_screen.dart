import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/app_paths.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_radius.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../models/studio.dart';
import '../../../../services/auth_service.dart';
import '../../../../services/database_service.dart';
import '../../../../widgets/app_button.dart';
import '../../../../widgets/app_icon.dart';
import '../../../../widgets/app_page.dart';
import '../../../../widgets/app_sheet.dart';
import '../../../../widgets/app_text_field.dart';
import '../../../../widgets/segmented_tabs.dart';
import '../../../../widgets/surface_card.dart';
import '../../../../widgets/tile_grid.dart';
import '../widgets/studio_cards.dart';

enum _Sort {
  popular('Popular'),
  rating('Highest rated'),
  price('Lowest price');

  const _Sort(this.label);

  final String label;
}

/// Discover: search, filter and browse every studio.
class StudioListScreen extends StatefulWidget {
  const StudioListScreen({super.key});

  @override
  State<StudioListScreen> createState() => _StudioListScreenState();
}

class _StudioListScreenState extends State<StudioListScreen> {
  final _search = TextEditingController();
  _Sort _sort = _Sort.popular;
  String? _area;
  int? _maxRate;
  double? _minRating;
  String? _facility;
  bool _refreshing = false;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  bool get _filtered =>
      _area != null ||
      _maxRate != null ||
      _minRating != null ||
      _facility != null ||
      _search.text.isNotEmpty;

  void _clearFilters() => setState(() {
    _area = _maxRate = _minRating = _facility = null;
    _search.clear();
  });

  List<Studio> _matching(List<Studio> all) {
    final query = _search.text.trim().toLowerCase();
    final found = [
      for (final s in all)
        if (s.online &&
            '${s.name} ${s.location}'.toLowerCase().contains(query) &&
            (_area == null || s.area == _area) &&
            (_maxRate == null || s.ratePerHour <= _maxRate!) &&
            (_minRating == null || s.rating >= _minRating!) &&
            (_facility == null || s.facilityLabels.contains(_facility)))
          s,
    ];
    switch (_sort) {
      case _Sort.popular:
        break;
      case _Sort.rating:
        found.sort((a, b) => b.rating.compareTo(a.rating));
      case _Sort.price:
        found.sort((a, b) => a.ratePerHour - b.ratePerHour);
    }
    return found;
  }

  Future<void> _refresh() async {
    if (_refreshing) return;
    setState(() => _refreshing = true);
    await AuthService.instance.refresh();
    if (mounted) setState(() => _refreshing = false);
  }

  /// Asks for one filter value. The first option, null, removes the filter.
  Future<void> _pick<T extends Object>(
    String title,
    String anyLabel,
    List<(T, String)> options,
    T? selected,
    ValueChanged<T?> apply,
  ) async {
    final picked = await pickOptionSheet<(T?,)>(
      context,
      title: title,
      selected: (selected,),
      options: [
        ((null,), anyLabel),
        for (final (value, label) in options) ((value,), label),
      ],
    );
    if (picked != null && mounted) setState(() => apply(picked.$1));
  }

  Future<void> _openSort() async {
    final picked = await showAppSheet<_Sort>(
      context,
      title: 'Sort Studios',
      builder: (sheet) => Column(
        spacing: 20,
        children: [
          SegmentedTabs(
            labels: [for (final s in _Sort.values) s.label],
            fontSize: 11,
            selected: _sort.index,
            onChanged: (i) => Navigator.pop(sheet, _Sort.values[i]),
          ),
          AppButton(
            'Clear Filters',
            style: AppButtonStyle.outline,
            onPressed: _filtered
                ? () {
                    Navigator.pop(sheet);
                    _clearFilters();
                  }
                : null,
          ),
        ],
      ),
    );
    if (picked != null && mounted) setState(() => _sort = picked);
  }

  List<Widget> _chips(List<Studio> all) => [
    _FilterChip(
      label: _area ?? 'Location',
      active: _area != null,
      onTap: () => _pick(
        'Location',
        'Anywhere',
        [
          for (final area in {for (final s in all) s.area}) (area, area),
        ],
        _area,
        (v) => _area = v,
      ),
    ),
    _FilterChip(
      label: _maxRate == null ? 'Price' : 'Up to ${Format.taka(_maxRate!)}/hr',
      active: _maxRate != null,
      onTap: () => _pick(
        'Price',
        'Any price',
        [
          for (final rate in const [600, 800, 1000, 1200])
            (rate, 'Up to ${Format.taka(rate)}/hr'),
        ],
        _maxRate,
        (v) => _maxRate = v,
      ),
    ),
    _FilterChip(
      label: _minRating == null ? 'Rating' : '$_minRating and up',
      active: _minRating != null,
      onTap: () => _pick(
        'Rating',
        'Any rating',
        [
          for (final r in const [4.5, 4.7, 4.8]) (r, '$r and up'),
        ],
        _minRating,
        (v) => _minRating = v,
      ),
    ),
    _FilterChip(
      label: _facility ?? 'Facilities',
      active: _facility != null,
      onTap: () => _pick(
        'Facilities',
        'Any facilities',
        [
          for (final f in {for (final s in all) ...s.facilityLabels}) (f, f),
        ],
        _facility,
        (v) => _facility = v,
      ),
    ),
  ];

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: DatabaseService.instance,
    builder: (context, _) {
      final all = DatabaseService.instance
          .getStudios()
          .where((s) => s.visible)
          .toList();
      final studios = _matching(all);
      return AppPage(
        maxWidth: AppBreakpoints.wideContentWidth,
        padding: EdgeInsets.zero,
        onRefresh: _refresh,
        header: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Row(
                spacing: 12,
                children: [
                  Expanded(
                    child: AppTextField(
                      controller: _search,
                      hint: 'Discover studios...',
                      height: 44,
                      horizontalPadding: 14,
                      prefix: const AppIcon(
                        'search',
                        size: 18,
                        color: AppColors.textSecondaryDark,
                      ),
                      textInputAction: TextInputAction.search,
                      onChanged: (_) => setState(() {}),
                    ),
                  ),
                  CircleIconButton(
                    tooltip: 'Sort and filter',
                    size: 44,
                    radius: AppRadius.sm,
                    border: AppColors.border,
                    icon: const AppIcon('sliders', size: 18),
                    onPressed: _openSort,
                  ),
                ],
              ),
            ),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              child: Row(spacing: 8, children: _chips(all)),
            ),
          ],
        ),
        child: Column(
          children: [
            InkWell(
              onTap: _refresh,
              child: SizedBox(
                height: 32,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const AppIcon(
                      'rotate_cw',
                      size: 14,
                      color: AppColors.primary,
                    ),
                    Text(
                      _refreshing ? 'Refreshing...' : 'Pull to refresh',
                      style: AppTypography.geist(
                        11,
                        color: AppColors.textSecondaryDark,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
              child: studios.isEmpty
                  ? _NoResults(onClear: _clearFilters)
                  : TileGrid(
                      minColumns: 2,
                      minTileWidth: 200,
                      children: [
                        for (final studio in studios)
                          StudioGridCard(
                            studio: studio,
                            onTap: () {
                              DatabaseService.instance.markViewed(studio.id);
                              context.push(AppPaths.studio(studio.id));
                            },
                          ),
                      ],
                    ),
            ),
          ],
        ),
      );
    },
  );
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({
    required this.label,
    required this.active,
    required this.onTap,
  });

  final String label;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    child: SurfaceCard(
      radius: AppRadius.pill,
      border: active ? AppColors.primary : AppColors.border,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      onTap: onTap,
      child: Row(
        spacing: 6,
        children: [
          Text(label, style: AppTypography.geist(12, weight: FontWeight.w500)),
          const AppIcon(
            'arrow_down',
            size: 10,
            color: AppColors.textSecondaryDark,
          ),
        ],
      ),
    ),
  );
}

class _NoResults extends StatelessWidget {
  const _NoResults({required this.onClear});

  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 40),
    child: Column(
      spacing: 16,
      children: [
        Text(
          'No studios match your search.',
          style: AppTypography.geist(14, color: AppColors.textSecondaryDark),
        ),
        SizedBox(
          width: 180,
          child: AppButton(
            'Clear Filters',
            height: 44,
            style: AppButtonStyle.surface,
            onPressed: onClear,
          ),
        ),
      ],
    ),
  );
}
