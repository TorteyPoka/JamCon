import 'dart:async';

import 'package:flutter/material.dart';

import '../../../../app/router/app_paths.dart';
import '../../../../app/router/navigation.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_radius.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/utils/app_clock.dart';
import '../../../../services/database_service.dart';
import '../../../../widgets/app_messages.dart';
import '../../../../widgets/responsive.dart';
import '../../../../widgets/surface_card.dart';
import '../widgets/notebook_header.dart';

/// One page of the notebook. Just type: it saves by itself.
class NoteScreen extends StatefulWidget {
  const NoteScreen({super.key, required this.noteKey, required this.title});

  final String noteKey;
  final String title;

  @override
  State<NoteScreen> createState() => _NoteScreenState();
}

class _NoteScreenState extends State<NoteScreen> {
  final _db = DatabaseService.instance;
  late final _text = TextEditingController(text: _db.noteText(widget.noteKey));
  final _focus = FocusNode();
  late final AppLifecycleListener _lifecycle;
  Timer? _saving;

  static const _maxLength = 20000;

  @override
  void initState() {
    super.initState();
    // Phones may close an app in the background without telling it.
    _lifecycle = AppLifecycleListener(onInactive: _save);
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    // Saving tells the screens below, which may not rebuild right now.
    final text = _text.text;
    if (_saving?.isActive ?? false) {
      _saving!.cancel();
      Future.microtask(() => _db.saveNote(widget.noteKey, text));
    }
    _focus.dispose();
    _text.dispose();
    super.dispose();
  }

  void _changed() {
    _saving?.cancel();
    _saving = Timer(const Duration(milliseconds: 800), _save);
    setState(() {});
  }

  void _save() {
    _saving?.cancel();
    _db.saveNote(widget.noteKey, _text.text);
  }

  /// Starts a new line with [start], or uses the empty line the cursor is on.
  void _addLine(String start) {
    final text = _text.text;
    final selection = _text.selection;
    final at = selection.isValid ? selection.end : text.length;
    final lineEnd = text.indexOf('\n', at);
    final end = lineEnd < 0 ? text.length : lineEnd;
    final empty = end == 0 || text[end - 1] == '\n';
    final added = '${empty ? '' : '\n'}$start';
    if (text.length + added.length > _maxLength) return;
    _text.value = TextEditingValue(
      text: text.replaceRange(end, end, added),
      selection: TextSelection.collapsed(offset: end + added.length),
    );
    _focus.requestFocus();
    _changed();
  }

  void _clear() {
    final before = _text.text;
    _text.clear();
    _save();
    setState(() {});
    showMessage(
      context,
      'Notes cleared',
      action: SnackBarAction(
        label: 'Undo',
        textColor: AppColors.secondary,
        onPressed: () {
          _db.saveNote(widget.noteKey, before);
          if (mounted) setState(() => _text.text = before);
        },
      ),
    );
  }

  String get _time {
    final now = AppClock.now();
    final hour = now.hour % 12 == 0 ? 12 : now.hour % 12;
    return '$hour:${'${now.minute}'.padLeft(2, '0')} '
        '${now.hour < 12 ? 'AM' : 'PM'}';
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: Column(
        children: [
          NotebookHeader(
            title: widget.title,
            onBack: () => context.popOr(AppPaths.jamNotes),
          ),
          Expanded(
            child: ContentWidth(
              child: TextField(
                controller: _text,
                focusNode: _focus,
                autofocus: _text.text.isEmpty,
                expands: true,
                maxLines: null,
                maxLength: _maxLength,
                buildCounter: (
                  _, {
                  required currentLength,
                  required isFocused,
                  maxLength,
                }) => null,
                keyboardType: TextInputType.multiline,
                textCapitalization: TextCapitalization.sentences,
                textAlignVertical: TextAlignVertical.top,
                style: AppTypography.sora(
                  15,
                  weight: FontWeight.w500,
                  height: 1.6,
                ),
                decoration: InputDecoration(
                  border: InputBorder.none,
                  contentPadding: const EdgeInsets.all(16),
                  hintText: 'Write anything about this jam...',
                  hintStyle: AppTypography.sora(
                    15,
                    weight: FontWeight.w500,
                    color: AppColors.textSecondaryDark,
                  ),
                ),
                onChanged: (_) => _changed(),
              ),
            ),
          ),
          ContentWidth(
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
              child: Row(
                spacing: 8,
                children: [
                  _chip('+ Song', () => _addLine('Song: ')),
                  _chip('+ Chords', () => _addLine('Chords: ')),
                  _chip('+ To practise', () => _addLine('To practise: ')),
                  _chip('+ Time', () => _addLine('$_time  ')),
                  if (_text.text.isNotEmpty) _chip('Clear', _clear),
                ],
              ),
            ),
          ),
        ],
      ),
    ),
  );

  Widget _chip(String label, VoidCallback onTap) => SurfaceCard(
    radius: AppRadius.pill,
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
    onTap: onTap,
    child: Text(label, style: AppTypography.geist(13, weight: FontWeight.w500)),
  );
}
