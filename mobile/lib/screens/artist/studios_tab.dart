import 'package:flutter/material.dart';

import '../../core/routes/app_routes.dart';
import '../../core/theme/app_theme.dart';
import '../../services/database_service.dart';
import '../../widgets/fade_in.dart';
import '../../widgets/glass_card.dart';

class StudiosTab extends StatefulWidget {
  const StudiosTab({super.key});

  @override
  State<StudiosTab> createState() => _StudiosTabState();
}

class _StudiosTabState extends State<StudiosTab> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    // TODO(MongoDB): load studios from the database (use FutureBuilder)
    final studios = DatabaseService.instance
        .getStudios()
        .where(
          (s) => (s.name + s.location).toLowerCase().contains(
            _query.toLowerCase(),
          ),
        )
        .toList();

    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          TextField(
            onChanged: (v) => setState(() => _query = v),
            decoration: const InputDecoration(
              hintText: 'Search studio or area...',
              prefixIcon: Icon(Icons.search),
            ),
          ),
          const SizedBox(height: 16),
          Expanded(
            child: ListView.builder(
              itemCount: studios.length,
              itemBuilder: (_, i) {
                final s = studios[i];
                return FadeIn(
                  index: i,
                  child: GlassCard(
                    onTap: () => Navigator.pushNamed(
                      context,
                      AppRoutes.studioDetail,
                      arguments: s,
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 56,
                          height: 56,
                          decoration: BoxDecoration(
                            gradient: AppColors.gradient,
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: const Icon(
                            Icons.music_note,
                            color: Colors.black,
                            size: 30,
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                s.name,
                                style: const TextStyle(
                                  fontSize: 17,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              Text(
                                s.location,
                                style: const TextStyle(color: Colors.white54),
                              ),
                              Text(
                                '৳${s.ratePerShift} / shift',
                                style: const TextStyle(color: AppColors.cyan),
                              ),
                            ],
                          ),
                        ),
                        Column(
                          children: [
                            const Icon(
                              Icons.star,
                              color: Colors.amber,
                              size: 18,
                            ),
                            Text(s.rating == 0 ? 'New' : s.rating.toString()),
                          ],
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
