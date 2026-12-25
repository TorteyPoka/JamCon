import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/app_paths.dart';
import '../../../../app/router/navigation.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_motion.dart';
import '../../../../app/theme/app_radius.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/utils/app_clock.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../models/studio.dart';
import '../../../../models/studio_shift.dart';
import '../../../../models/booking.dart';
import '../../../../services/auth_service.dart';
import '../../../../services/database_service.dart';
import '../../../community/presentation/widgets/feedback_sheets.dart';
import '../../../community/presentation/widgets/stars.dart';
import '../../../../widgets/expandable.dart';
import '../../../../widgets/progress_motion.dart';
import '../../../../widgets/app_image.dart';
import '../../../../widgets/app_button.dart';
import '../../../../widgets/app_icon.dart';
import '../../../../widgets/app_messages.dart';
import '../../../../widgets/app_page.dart';
import '../../../../widgets/motion.dart';
import '../../../../widgets/responsive.dart';
import '../../../../widgets/route_button.dart';
import '../../../../widgets/studio_map.dart';
import '../../../../widgets/surface_card.dart';

import 'dart:ui' show PointerDeviceKind;

class StudioDetailsScreen extends StatefulWidget {
  const StudioDetailsScreen({super.key, required this.studioID});

  final String studioID;

  @override
  State<StudioDetailsScreen> createState() => _StudioDetailsScreenState();
}

class _StudioDetailsScreenState extends State<StudioDetailsScreen> {
  @override
  void initState() {
    super.initState();
    _loadShifts();
  }

  bool _loading = true;

  Future<void> _loadShifts() async {
    try {
      await DatabaseService.instance.loadShifts(
        widget.studioID,
        AppClock.today,
      );
    } catch (e) {
      debugPrint('Loading shifts failed: $e');
    }
    if (mounted) setState(() => _loading = false);
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: DatabaseService.instance,
    builder: (context, _) {
      final studio = DatabaseService.instance.studioById(widget.studioID);
      if (studio == null) {
        return AppPage(
          header: ScreenHeader(
            'Studio not found',
            onBack: () => context.popOr(AppPaths.studios),
          ),
          child: const SizedBox.shrink(),
        );
      }
      void book([StudioShift? shift]) =>
          context.push(AppPaths.book(studio.id, shift: shift));

      return AppPage(
        behindStatusBar: true,
        padding: EdgeInsets.zero,
        bottomBar: BottomActionBar(
          raised: true,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: AppButton('Book Now', onPressed: book),
          ),
        ),
        child: Column(
          children: [
            _Hero(studio: studio),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: 20,
                children: [
                  for (final (i, part) in [
                    _Title(studio: studio),
                    const CardLine(),
                    _Section(
                      title: 'Facilities',
                      child: _Facilities(labels: studio.facilityLabels),
                    ),
                    _TodaysShifts(
                      studio: studio,
                      onBook: book,
                      loading:
                          _loading &&
                          !DatabaseService.instance.shiftsLoaded(
                            studio.id,
                            AppClock.today,
                          ),
                    ),
                    _Section(
                      title: 'Where are We Located?',
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        spacing: 10,
                        children: [
                          MapPreview(studio: studio),
                          BestRouteButton(studio: studio),
                        ],
                      ),
                    ),
                    _MyJams(studio: studio),
                    if (studio.reviews.isNotEmpty)
                      _Section(
                        title: 'Musician Reviews',
                        child: Column(
                          spacing: 8,
                          children: [
                            for (final review in studio.reviews.take(20))
                              _ReviewCard(review: review),
                          ],
                        ),
                      ),
                  ].indexed)
                    Reveal(index: i, child: part),
                ],
              ),
            ),
          ],
        ),
      );
    },
  );
}

class _Section extends StatelessWidget {
  const _Section({required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: 8,
    children: [
      Text(title, style: AppTypography.sora(14)),
      child,
    ],
  );
}

/// The artist's own notes and rating of this studio, and a way to complain.
class _MyJams extends StatelessWidget {
  const _MyJams({required this.studio});

  final Studio studio;

  @override
  Widget build(BuildContext context) {
    final db = DatabaseService.instance;
    final user = AuthService.instance.currentUser;
    final sessions = [
      if (user != null)
        for (final b in db.sessionsWithNotes(user.id))
          if (b.studioId == studio.id) b,
    ];
    final over = sessions
        .where((b) => b.status == BookingStatus.completed)
        .firstOrNull;
    AppButton button(String label, VoidCallback onPressed) => AppButton(
      label,
      height: 42,
      fontSize: 13,
      style: AppButtonStyle.surface,
      onPressed: onPressed,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 10,
      children: [
        if (sessions.firstOrNull case final latest?)
          button(
            'My JamNotes Here',
            () => context.push(AppPaths.note(latest.noteKey)),
          ),
        Row(
          spacing: 10,
          children: [
            if (over != null)
              Expanded(
                child: button(
                  db.reviewOf(over) == null ? 'Rate Studio' : 'Change Rating',
                  () => showRatingSheet(context, over),
                ),
              ),
            Expanded(
              child: button(
                'Complain',
                () => showComplaintSheet(context, studio: studio),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _Hero extends StatefulWidget {
  const _Hero({required this.studio});

  final Studio studio;

  @override
  State<_Hero> createState() => _HeroState();
}

class _HeroState extends State<_Hero> {
  int _page = 0;

  /// The card this page was opened from.
  final _photo = StudioPhotoHero.tapped;

  @override
  Widget build(BuildContext context) {
    final studio = widget.studio;
    final saved = DatabaseService.instance.isBookmarked(studio.id);
    return SizedBox(
      height: 220,
      child: Stack(
        children: [
          ScrollConfiguration(
            // Lets a mouse drag the carousel on desktop.
            behavior: ScrollConfiguration.of(context).copyWith(
              dragDevices: PointerDeviceKind.values.toSet(),
              scrollbars: false,
            ),
            child: PageView(
              onPageChanged: (page) => setState(() => _page = page),
              children: [
                for (final (i, image) in studio.heroImages.indexed)
                  if (i == 0 && _photo != null)
                    Hero(
                      tag: _photo.tag,
                      child: AppImage(image, preview: _photo.photo),
                    )
                  else
                    AppImage(image),
              ],
            ),
          ),
          Positioned(
            left: 16,
            right: 16,
            top: MediaQuery.paddingOf(context).top,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                AppBackButton(
                  color: AppColors.overlayButton,
                  outlined: false,
                  onPressed: () => context.popOr(AppPaths.studios),
                ),
                CircleIconButton(
                  tooltip: saved ? 'Remove bookmark' : 'Bookmark',
                  color: AppColors.overlayButton,
                  icon: MorphIcon(
                    state: saved,
                    child: saved
                        ? const Icon(
                            Icons.bookmark_rounded,
                            size: 20,
                            color: AppColors.brandPink,
                          )
                        : const AppIcon('bookmark', size: 16),
                  ),
                  onPressed: () {
                    DatabaseService.instance.toggleBookmark(studio.id);
                    showMessage(
                      context,
                      saved ? 'Bookmark removed' : 'Studio bookmarked',
                    );
                  },
                ),
              ],
            ),
          ),
          if (studio.heroImages.length > 1)
            Positioned(
              left: 0,
              right: 0,
              bottom: 12,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                spacing: 6,
                children: [
                  for (var i = 0; i < studio.heroImages.length; i++)
                    AnimatedContainer(
                      duration: AppMotion.of(context, AppMotion.medium),
                      curve: AppMotion.curve,
                      width: i == _page ? 16 : 4,
                      height: 4,
                      decoration: BoxDecoration(
                        color: i == _page
                            ? AppColors.primary
                            : const Color(0x80FFFFFF),
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _Title extends StatelessWidget {
  const _Title({required this.studio});

  final Studio studio;

  @override
  Widget build(BuildContext context) {
    final muted = AppTypography.geist(12, color: AppColors.textMuted);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 10,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(studio.name, style: AppTypography.headlineSmall),
            ),
            Text(
              '${Format.taka(studio.ratePerHour)}/hr',
              style: AppTypography.sora(18, color: AppColors.secondary),
            ),
          ],
        ),
        Row(
          spacing: 12,
          children: [
            Row(
              spacing: 4,
              children: [
                AppIcon('star', size: 14, color: AppColors.warning),
                Text(
                  studio.rating > 0 ? '${studio.rating}' : 'New',
                  style: AppTypography.geist(12, weight: FontWeight.w700),
                ),
                if (studio.reviewCount > 0)
                  Text('(${studio.reviewCount} Reviews)', style: muted),
              ],
            ),
            SizedBox.square(
              dimension: 4,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: AppColors.textMuted,
                  shape: BoxShape.circle,
                ),
              ),
            ),
            Expanded(
              child: Row(
                spacing: 4,
                children: [
                  const AppIcon('map_pin', size: 12, color: AppColors.primary),
                  Flexible(
                    child: Text(
                      studio.landmark.isEmpty ? studio.area : studio.landmark,
                      overflow: TextOverflow.ellipsis,
                      style: muted,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _Facilities extends StatelessWidget {
  const _Facilities({required this.labels});

  final List<String> labels;

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    scrollDirection: Axis.horizontal,
    clipBehavior: Clip.none,
    child: Row(
      spacing: 8,
      children: [
        for (final label in labels)
          SurfaceCard(
            radius: AppRadius.xs,
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            child: Text(label, style: AppTypography.geist(11)),
          ),
      ],
    ),
  );
}

class _TodaysShifts extends StatelessWidget {
  const _TodaysShifts({
    required this.studio,
    required this.onBook,
    required this.loading,
  });

  final bool loading;

  final Studio studio;
  final void Function([StudioShift?]) onBook;

  @override
  Widget build(BuildContext context) {
    final open = [
      for (final shift in StudioShift.values)
        if (DatabaseService.instance.isShiftOpen(studio, AppClock.today, shift))
          shift,
    ];
    return SizedBox(
      height: 96,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned(
            top: 12,
            child: Text(
              "Today's Available Shifts",
              style: AppTypography.sora(14),
            ),
          ),
          Positioned(top: 5, right: 1, child: _CalendarButton(onTap: onBook)),
          Positioned(
            // The row scrolls to the screen edges.
            left: -16,
            right: -16,
            top: 46,
            height: 50,
            child: loading
                ? const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 16),
                    child: Row(
                      spacing: 8,
                      children: [
                        Skeleton(width: 110, height: 50),
                        Skeleton(width: 110, height: 50),
                      ],
                    ),
                  )
                : open.isEmpty
                ? Padding(
                    padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
                    child: Text(
                      'No shifts left today. Pick another day in the calendar.',
                      style: AppTypography.geist(
                        12,
                        color: AppColors.textMuted,
                      ),
                    ),
                  )
                : ListView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    children: [
                      for (final shift in open)
                        Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: SizedBox(
                            width: 110,
                            child: SurfaceCard(
                              radius: AppRadius.sm,
                              border: AppColors.primary,
                              padding: const EdgeInsets.all(10),
                              onTap: () => onBook(shift),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                spacing: 4,
                                children: [
                                  Text(
                                    Format.hour(shift.startHour),
                                    style: AppTypography.geist(
                                      10,
                                      color: AppColors.textMuted,
                                    ),
                                  ),
                                  Text(
                                    'AVAILABLE',
                                    style: AppTypography.geist(
                                      10,
                                      weight: FontWeight.w700,
                                      color: AppColors.success,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }
}

/// Spelled as in the design.
class _CalendarButton extends StatelessWidget {
  const _CalendarButton({required this.onTap});

  final void Function([StudioShift?]) onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    child: Material(
      color: AppColors.m3PrimaryLight,
      shape: const StadiumBorder(),
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: () => onTap(),
        child: const SizedBox(
          width: 105,
          height: 32,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            spacing: 4,
            children: [
              AppIcon('calendar_filled', size: 20, color: Colors.white),
              Text('Calender', style: AppTypography.materialLabel),
            ],
          ),
        ),
      ),
    ),
  );
}

class _ReviewCard extends StatelessWidget {
  const _ReviewCard({required this.review});

  final StudioReview review;

  @override
  Widget build(BuildContext context) => SurfaceCard(
    radius: AppRadius.sm,
    outlined: false,
    padding: const EdgeInsets.all(10),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 4,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Text(
                review.author,
                style: AppTypography.geist(12, weight: FontWeight.w700),
              ),
            ),
            Text(
              review.when,
              style: AppTypography.geist(10, color: AppColors.textMuted),
            ),
          ],
        ),
        Stars(review.rating, size: 12),
        if (review.text.isNotEmpty)
          ExpandableText(
            review.text,
            style: AppTypography.geist(11, color: AppColors.textMuted),
          ),
      ],
    ),
  );
}
