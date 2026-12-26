import 'package:flutter/material.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_radius.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../models/complaint.dart';
import '../../../../widgets/expandable.dart';
import '../../../../widgets/status_badge.dart';
import '../../../../widgets/surface_card.dart';

/// A complaint with its answer. [action] is for admins.
class ComplaintCard extends StatelessWidget {
  const ComplaintCard({
    super.key,
    required this.complaint,
    this.showAuthor = false,
    this.action,
  });

  final Complaint complaint;
  final bool showAuthor;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final muted = AppTypography.geist(12, color: AppColors.textMuted);
    final about = complaint.studioName;
    return SurfaceCard(
      radius: AppRadius.card,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 8,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  about.isEmpty ? complaint.topic.label : about,
                  style: AppTypography.sora(14),
                ),
              ),
              const SizedBox(width: 8),
              StatusBadge(
                complaint.resolved ? 'RESOLVED' : 'OPEN',
                color: complaint.resolved
                    ? AppColors.success
                    : AppColors.warning,
              ),
            ],
          ),
          Text(
            [
              if (showAuthor) complaint.author,
              if (about.isNotEmpty) complaint.topic.label,
              Format.ago(complaint.createdAt),
            ].join(' · '),
            style: muted,
          ),
          ExpandableText(
            complaint.body,
            style: AppTypography.geist(13, height: 1.4),
          ),
          if (complaint.reply.isNotEmpty) ...[
            const CardLine(),
            Text('JamCon answered', style: muted),
            ExpandableText(
              complaint.reply,
              style: AppTypography.geist(13, height: 1.4),
            ),
          ],
          ?action,
        ],
      ),
    );
  }
}
