import 'package:flutter/material.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../models/complaint.dart';
import '../../../../services/auth_service.dart';
import '../../../../services/database_service.dart';
import '../../../../widgets/motion.dart';
import '../../../../widgets/app_button.dart';
import '../../../../widgets/app_messages.dart';
import '../../../../widgets/app_page.dart';
import '../../../../widgets/app_sheet.dart';
import '../../../../widgets/fields_form.dart';
import '../../../../widgets/responsive.dart';
import '../../../../widgets/segmented_tabs.dart';
import '../../../community/presentation/widgets/complaint_card.dart';

/// What artists complained about.
class AdminComplaintsScreen extends StatefulWidget {
  const AdminComplaintsScreen({super.key});

  @override
  State<AdminComplaintsScreen> createState() => _AdminComplaintsScreenState();
}

class _AdminComplaintsScreenState extends State<AdminComplaintsScreen> {
  bool _resolved = false;

  Future<void> _answer(Complaint complaint) async {
    var answer = '';
    final sent = await showAppSheet<bool>(
      context,
      title: 'Answer ${complaint.author}',
      subtitle: 'The complaint counts as resolved afterwards.',
      builder: (_) => FieldsForm(
        fields: const [('YOUR ANSWER', '', TextInputType.multiline)],
        validate: (values) => values[0].isEmpty
            ? 'Write what you did about it.'
            : values[0].length > 2000
            ? 'Shorten it to 2000 characters.'
            : null,
        saveLabel: 'Send and Resolve',
        onSave: (values) => answer = values[0],
      ),
    );
    if (!(sent ?? false) || !mounted) return;
    await runAction(
      context,
      () => DatabaseService.instance.answerComplaint(complaint, answer),
      done: 'Answer sent',
    );
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: DatabaseService.instance,
    builder: (context, _) {
      final all = DatabaseService.instance.complaints;
      final open = all.where((c) => !c.resolved).length;
      final shown = all.where((c) => c.resolved == _resolved).toList();
      return AppPage(
        onRefresh: AuthService.instance.refresh,
        header: Column(
          children: [
            const ScreenHeader('Complaints'),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: SegmentedTabs(
                labels: ['Open ($open)', 'Resolved (${all.length - open})'],
                selected: _resolved ? 1 : 0,
                onChanged: (i) => setState(() => _resolved = i == 1),
              ),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 12,
          children: [
            if (shown.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 40),
                child: Text(
                  _resolved
                      ? 'You have not resolved a complaint yet.'
                      : 'No open complaints.',
                  textAlign: TextAlign.center,
                  style: AppTypography.geist(
                    14,
                    color: AppColors.textSecondaryDark,
                  ),
                ),
              ),
            for (final (i, complaint) in shown.indexed)
              Reveal(
                index: i,
                child: ComplaintCard(
                  complaint: complaint,
                  showAuthor: true,
                  action: complaint.resolved
                      ? null
                      : AppButton(
                          'Answer',
                          height: 40,
                          fontSize: 13,
                          onPressed: () => _answer(complaint),
                        ),
                ),
              ),
          ],
        ),
      );
    },
  );
}
