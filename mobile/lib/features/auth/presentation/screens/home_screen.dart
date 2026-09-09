import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Home Screen')),
      body: Center(
        child: ElevatedButton.icon(
          onPressed: () => context.go('/studios'),
          icon: const Icon(Icons.music_note),
          label: const Text('Browse Studios'),
        ),
      ),
    );
  }
}
