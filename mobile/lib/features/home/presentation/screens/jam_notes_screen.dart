import 'package:flutter/material.dart';

import '../../../../app/router/app_paths.dart';
import '../../../../app/router/navigation.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../services/database_service.dart';
import '../../../../widgets/app_button.dart';
import '../../../../widgets/app_messages.dart';
import '../../../../widgets/responsive.dart';
import '../widgets/notebook_background.dart';

/// The artist's set list. Tap a line to edit it, or the empty space below to
/// add one.
class JamNotesScreen extends StatefulWidget {
  const JamNotesScreen({super.key});

  @override
  State<JamNotesScreen> createState() => _JamNotesScreenState();
}

class _JamNotesScreenState extends State<JamNotesScreen> {
  final _db = DatabaseService.instance;
  final _editor = TextEditingController();
  final _focus = FocusNode();
  late List<String> _notes = List.of(_db.notes);
  int? _editing;

  @override
  void initState() {
    super.initState();
    _focus.addListener(() {
      if (!_focus.hasFocus) _finish();
    });
  }

  @override
  void dispose() {
    _focus.dispose();
    _editor.dispose();
    super.dispose();
  }

  void _edit(int index) {
    _finish();
    // Finishing may have removed an empty line above this one.
    final target = index.clamp(0, _notes.length);
    setState(() {
      if (target == _notes.length) _notes.add('');
      _editing = target;
      _editor.text = _notes[target];
    });
    _focus.requestFocus();
  }

  void _finish() {
    final index = _editing;
    if (index == null || !mounted) return;
    setState(() {
      _notes[index] = _editor.text.trim();
      _notes.removeWhere((note) => note.isEmpty);
      _editing = null;
    });
    _db.saveNotes(_notes);
  }

  void _submit() {
    final next = _editing! + 1;
    final isLast = next == _notes.length;
    final hasText = _editor.text.trim().isNotEmpty;
    _finish();
    if (isLast && hasText) _edit(next);
  }

  void _clear() {
    _focus.unfocus();
    _finish();
    final before = _notes;
    if (before.isEmpty) return;
    setState(() => _notes = []);
    _db.saveNotes(_notes);
    showMessage(
      context,
      'Notes cleared',
      action: SnackBarAction(
        label: 'Undo',
        textColor: AppColors.secondary,
        onPressed: () {
          _db.saveNotes(before);
          if (mounted) setState(() => _notes = before);
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      bottom: false,
      child: Column(
        children: [
          SizedBox(
            height: 51,
            child: NotebookBackground(
              widthFactor: 1.2383,
              leftFactor: -.1347,
              topFactor: -254.6 / 390,
              child: Stack(
                children: [
                  Positioned(
                    left: 15,
                    top: 9,
                    child: AppBackButton(
                      color: AppColors.primary,
                      border: null,
                      onPressed: () => context.popOr(AppPaths.home),
                    ),
                  ),
                  Positioned(
                    left: 0,
                    right: 6,
                    top: 13,
                    child: Text(
                      'JamNotes',
                      textAlign: TextAlign.center,
                      style: AppTypography.sora(20, color: Colors.black),
                    ),
                  ),
                ],
              ),
            ),
          ),
          Expanded(
            child: ContentWidth(
              child: LayoutBuilder(
                builder: (context, constraints) => Stack(
                  children: [
                    Positioned.fill(
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () => _edit(_notes.length),
                        child: SingleChildScrollView(
                          padding: const EdgeInsets.fromLTRB(16, 16, 16, 72),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              for (var i = 0; i < _notes.length; i++) _line(i),
                              if (_notes.isEmpty)
                                Text(
                                  'Tap to add a note',
                                  style: AppTypography.sora(
                                    15,
                                    color: AppColors.textSecondaryDark,
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    Positioned(
                      right: 17,
                      bottom: 22,
                      child: _ClearButton(onPressed: _clear),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    ),
  );

  Widget _line(int i) {
    final style = AppTypography.sora(15);
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => _edit(i),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 22.5,
            child: Padding(
              padding: const EdgeInsets.only(right: 4),
              child: Text(
                '${i + 1}.',
                textAlign: TextAlign.right,
                softWrap: false,
                style: style,
              ),
            ),
          ),
          Expanded(
            child: i == _editing
                ? TextField(
                    controller: _editor,
                    focusNode: _focus,
                    style: style,
                    maxLines: null,
                    textInputAction: TextInputAction.done,
                    decoration: const InputDecoration.collapsed(hintText: ''),
                    onSubmitted: (_) => _submit(),
                  )
                : Text(_notes[i], style: style),
          ),
        ],
      ),
    );
  }
}

class _ClearButton extends StatelessWidget {
  const _ClearButton({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    child: Material(
      color: AppColors.m3OnPrimaryDark,
      elevation: 1,
      shape: const StadiumBorder(),
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: onPressed,
        child: const SizedBox(
          height: 40,
          width: 66,
          child: Center(
            child: Text('Clear', style: AppTypography.materialLabel),
          ),
        ),
      ),
    ),
  );
}
