import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/app_paths.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../models/studio.dart';
import '../../../../services/auth_service.dart';
import '../../../../services/database_service.dart';
import '../../../../widgets/motion.dart';
import '../../../../widgets/app_page.dart';
import '../../../../widgets/responsive.dart';
import '../../../../widgets/segmented_tabs.dart';
import '../../../studios/presentation/widgets/studio_cards.dart';

/// Every studio by the admin's decision. Opens on the ones that wait for it.
class AdminStudiosScreen extends StatefulWidget {
  const AdminStudiosScreen({super.key});

  @override
  State<AdminStudiosScreen> createState() => _AdminStudiosScreenState();
}

class _AdminStudiosScreenState extends State<AdminStudiosScreen> {
  StudioApproval _shown = StudioApproval.pending;

  static const _tabs = {
    StudioApproval.pending: ('Waiting', 'No studio is waiting for you.'),
    StudioApproval.approved: ('Approved', 'You have not approved a studio.'),
    StudioApproval.rejected: ('Rejected', 'You have not rejected a studio.'),
  };

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: DatabaseService.instance,
    builder: (context, _) {
      final all = DatabaseService.instance.getStudios();
      List<Studio> of(StudioApproval approval) => [
        for (final s in all)
          if (s.approval == approval) s,
      ];
      final studios = of(_shown);
      return AppPage(
        onRefresh: AuthService.instance.refresh,
        header: Column(
          children: [
            const ScreenHeader('Studios'),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: SegmentedTabs(
                fontSize: 12,
                labels: [
                  for (final MapEntry(:key, :value) in _tabs.entries)
                    '${value.$1} (${of(key).length})',
                ],
                selected: _shown.index,
                onChanged: (i) =>
                    setState(() => _shown = StudioApproval.values[i]),
              ),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 10,
          children: [
            if (studios.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 40),
                child: Text(
                  _tabs[_shown]!.$2,
                  textAlign: TextAlign.center,
                  style: AppTypography.geist(
                    14,
                    color: AppColors.textSecondaryDark,
                  ),
                ),
              ),
            for (final (i, studio) in studios.indexed)
              Reveal(
                index: i,
                child: StudioRow(
                  studio: studio,
                  onTap: () => context.push(AppPaths.adminStudio(studio.id)),
                ),
              ),
          ],
        ),
      );
    },
  );
}
