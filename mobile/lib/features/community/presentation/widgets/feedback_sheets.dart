import 'package:flutter/material.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../models/booking.dart';
import '../../../../models/complaint.dart';
import '../../../../models/studio.dart';
import '../../../../services/backend/backend.dart';
import '../../../../services/database_service.dart';
import '../../../../widgets/app_button.dart';
import '../../../../widgets/app_messages.dart';
import '../../../../widgets/app_sheet.dart';
import '../../../../widgets/app_text_field.dart';
import '../../../../widgets/surface_card.dart';
import 'stars.dart';

/// Lets the artist rate the studio of a session that is over. [stars] is what
/// they already tapped.
Future<void> showRatingSheet(
  BuildContext context,
  Booking booking, {
  int stars = 0,
}) async {
  final old = DatabaseService.instance.reviewOf(booking);
  final sent = await showAppSheet<bool>(
    context,
    title: old == null ? 'Rate This Studio' : 'Change Your Rating',
    subtitle: booking.studioName,
    builder: (_) => _FeedbackForm(
      stars: stars > 0 ? stars : old?.rating ?? 0,
      text: old?.text ?? '',
      label: 'YOUR REVIEW (OPTIONAL)',
      hint: 'How were the sound, the gear and the room?',
      maxLength: 1000,
      button: 'Send Rating',
      send: (stars, _, text) =>
          DatabaseService.instance.rateSession(booking, stars!, text),
    ),
  );
  if ((sent ?? false) && context.mounted) {
    showMessage(context, 'Thanks for your rating');
  }
}

/// Sends a complaint to JamCon, about a [booking], a [studio] or anything.
Future<void> showComplaintSheet(
  BuildContext context, {
  Studio? studio,
  Booking? booking,
}) async {
  final about = booking?.studioName ?? studio?.name;
  final sent = await showAppSheet<bool>(
    context,
    title: 'Complain to JamCon',
    subtitle: about == null
        ? 'Tell us what went wrong. Only JamCon reads it.'
        : 'About $about. Only JamCon reads it, not the studio.',
    builder: (_) => _FeedbackForm(
      topic: booking != null
          ? ComplaintTopic.booking
          : studio != null
          ? ComplaintTopic.studio
          : ComplaintTopic.app,
      text: '',
      label: 'WHAT HAPPENED?',
      hint: 'Describe the problem',
      maxLength: 2000,
      button: 'Send Complaint',
      send: (_, topic, text) => DatabaseService.instance.fileComplaint(
        topic!,
        text,
        studio: studio,
        booking: booking,
      ),
    ),
  );
  if ((sent ?? false) && context.mounted) {
    showMessage(context, 'Sent. Follow it under Profile, My Complaints.');
  }
}

/// Text with either stars or a topic above it.
class _FeedbackForm extends StatefulWidget {
  const _FeedbackForm({
    this.stars,
    this.topic,
    required this.text,
    required this.label,
    required this.hint,
    required this.maxLength,
    required this.button,
    required this.send,
  });

  final int? stars;
  final ComplaintTopic? topic;
  final String text;
  final String label;
  final String hint;
  final int maxLength;
  final String button;
  final Future<void> Function(int? stars, ComplaintTopic? topic, String text)
  send;

  @override
  State<_FeedbackForm> createState() => _FeedbackFormState();
}

class _FeedbackFormState extends State<_FeedbackForm> {
  late final _text = TextEditingController(text: widget.text);
  late int? _stars = widget.stars;
  late ComplaintTopic? _topic = widget.topic;
  bool _sending = false;
  String? _problem;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  String? _check(String text) => _stars == 0
      ? 'Tap the stars first.'
      : _topic != null && text.isEmpty
      ? 'Describe the problem first.'
      : text.length > widget.maxLength
      ? 'Shorten it to ${widget.maxLength} characters.'
      : null;

  Future<void> _send() async {
    final text = _text.text.trim();
    final problem = _check(text);
    setState(() => _problem = problem);
    if (problem != null) return;
    setState(() => _sending = true);
    try {
      await widget.send(_stars, _topic, text);
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      debugPrint('Sending failed: $e');
      if (mounted) {
        setState(() {
          _sending = false;
          _problem = describeError(e);
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: 16,
    children: [
      if (_stars case final stars?)
        StarPicker(
          rating: stars,
          onChanged: (value) => setState(() => _stars = value),
        ),
      if (_topic != null)
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final topic in ComplaintTopic.values)
              SurfaceCard(
                radius: 20,
                border: topic == _topic ? AppColors.primary : AppColors.border,
                color: topic == _topic
                    ? AppColors.primaryTint
                    : AppColors.surfaceDark,
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 8,
                ),
                onTap: () => setState(() => _topic = topic),
                child: Text(topic.label, style: AppTypography.geist(12)),
              ),
          ],
        ),
      AppTextField(
        label: widget.label,
        controller: _text,
        hint: widget.hint,
        compact: true,
        maxLines: 6,
        keyboardType: TextInputType.multiline,
      ),
      if (_problem != null)
        Text(
          _problem!,
          style: AppTypography.geist(12, color: AppColors.danger),
        ),
      AppButton(widget.button, loading: _sending, onPressed: _send),
    ],
  );
}
