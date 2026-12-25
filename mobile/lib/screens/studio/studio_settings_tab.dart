import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../models/studio.dart';
import '../../services/database_service.dart';
import '../../widgets/glass_card.dart';

class StudioSettingsTab extends StatefulWidget {
  final Studio studio;
  const StudioSettingsTab({super.key, required this.studio});

  @override
  State<StudioSettingsTab> createState() => _StudioSettingsTabState();
}

class _StudioSettingsTabState extends State<StudioSettingsTab> {
  late final _rate = TextEditingController(
    text: widget.studio.ratePerShift.toString(),
  );
  final _newShift = TextEditingController();

  @override
  void dispose() {
    _rate.dispose();
    _newShift.dispose();
    super.dispose();
  }

  void _save() =>
      DatabaseService.instance.updateStudio(widget.studio); // TODO(MongoDB)

  @override
  Widget build(BuildContext context) {
    final studio = widget.studio;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const Text(
          'Price per shift (৳)',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: _rate,
          keyboardType: TextInputType.number,
          onChanged: (v) {
            studio.ratePerShift = int.tryParse(v) ?? studio.ratePerShift;
            _save();
          },
        ),
        const SizedBox(height: 24),
        const Text(
          'Daily shifts (applied to every day of every month)',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        for (final shift in List.of(studio.shifts))
          GlassCard(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(shift),
                IconButton(
                  icon: const Icon(Icons.delete, color: Colors.redAccent),
                  onPressed: () {
                    setState(() => studio.shifts.remove(shift));
                    _save();
                  },
                ),
              ],
            ),
          ),
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _newShift,
                decoration: const InputDecoration(hintText: 'e.g. 10pm - 1am'),
              ),
            ),
            IconButton(
              icon: const Icon(
                Icons.add_circle,
                color: AppColors.cyan,
                size: 34,
              ),
              onPressed: () {
                if (_newShift.text.trim().isEmpty) return;
                setState(() => studio.shifts.add(_newShift.text.trim()));
                _newShift.clear();
                _save();
              },
            ),
          ],
        ),
      ],
    );
  }
}
