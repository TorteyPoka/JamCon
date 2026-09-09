import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/theme/app_spacing.dart';

class StudioListScreen extends StatelessWidget {
  const StudioListScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Jamming Studios'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.go('/home'),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        children: [
          Card(
            child: ListTile(
              title: const Text('Audio Temple'),
              subtitle: const Text('Dhaka - ৳1000/session'),
              trailing: const Icon(Icons.arrow_forward_ios),
              onTap: () => context.push('/studios/jampad-001'),
            ),
          ),
        ],
      ),
    );
  }
}
