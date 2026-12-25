import 'package:flutter/material.dart';

import '../../../../app/router/app_paths.dart';
import '../../../../app/router/navigation.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../services/auth_service.dart';
import '../../../../services/database_service.dart';
import '../../../../widgets/motion.dart';
import '../../../../widgets/app_button.dart';
import '../../../../widgets/app_page.dart';
import '../../../../widgets/responsive.dart';
import '../widgets/complaint_card.dart';
import '../widgets/feedback_sheets.dart';

/// What the artist complained about, and what JamCon answered.
class ComplaintsScreen extends StatelessWidget {
  const ComplaintsScreen({super.key});

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: DatabaseService.instance,
    builder: (context, _) {
      final complaints = DatabaseService.instance.complaints;
      return AppPage(
        onRefresh: AuthService.instance.refresh,
        header: ScreenHeader(
          'My Complaints',
          onBack: () => context.popOr(AppPaths.profile),
        ),
        bottomBar: BottomActionBar(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: AppButton(
              'New Complaint',
              onPressed: () => showComplaintSheet(context),
            ),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 12,
          children: [
            if (complaints.isEmpty)
              Text(
                'You have not complained about anything. If something goes '
                'wrong with a studio, a booking, a payment or the app, tell '
                'us here.',
                style: AppTypography.geist(
                  13,
                  height: 1.5,
                  color: AppColors.textSecondaryDark,
                ),
              ),
            for (final (i, complaint) in complaints.indexed)
              Reveal(
                index: i,
                child: ComplaintCard(complaint: complaint),
              ),
          ],
        ),
      );
    },
  );
}
