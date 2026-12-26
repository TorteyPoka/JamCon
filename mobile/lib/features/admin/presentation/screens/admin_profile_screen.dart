import 'package:flutter/material.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../services/auth_service.dart';
import '../../../../widgets/menu_rows.dart';
import '../../../../widgets/app_button.dart';
import '../../../../widgets/app_page.dart';
import '../../../../widgets/responsive.dart';
import '../../../profile/presentation/widgets/account_sheets.dart';

class AdminProfileScreen extends StatelessWidget {
  const AdminProfileScreen({super.key});

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: AuthService.instance,
    builder: (context, _) {
      final user = AuthService.instance.currentUser;
      if (user == null) return const SizedBox.shrink();
      return AppPage(
        ambient: true,
        header: const ScreenHeader('Admin'),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(user.name, style: AppTypography.sora(18)),
            const SizedBox(height: 4),
            Text(
              user.email,
              style: AppTypography.geist(13, color: AppColors.textMuted),
            ),
            const SizedBox(height: 24),
            MenuCard(
              icon: 'sliders',
              label: 'Appearance',
              onTap: () => showAppearanceSheet(context),
            ),
            const SizedBox(height: 24),
            AppButton(
              'Log Out',
              height: 44,
              fontSize: 13,
              style: AppButtonStyle.dangerText,
              onPressed: () => confirmLogOut(context),
            ),
          ],
        ),
      );
    },
  );
}
