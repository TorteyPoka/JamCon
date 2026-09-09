import 'package:flutter/material.dart';
import 'package:jamcon/app/theme/app_spacing.dart';

class StudioDetailsScreen extends StatelessWidget {
  final String studioID;

  const StudioDetailsScreen({super.key, required this.studioID});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Studio Details')),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Audio Temple Pad',
              style: Theme.of(context).textTheme.headlineMedium,
            ),
            const SizedBox(height: AppSpacing.md),
            const Text('Dhaka'),
            const SizedBox(height: AppSpacing.sm),
            const Text('৳1000/session'),
            const SizedBox(height: AppSpacing.sm),
            Text('Studio ID: $studioID'),
          ],
        ),
      ),
    );
  }
}
