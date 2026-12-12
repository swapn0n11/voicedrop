import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../../models/action_item.dart';
import '../../theme/voicedrop_theme.dart';

class EditTaskSheet extends StatefulWidget {
  const EditTaskSheet({
    super.key,
    required this.item,
    required this.onSave,
    required this.onDelete,
  });

  final ActionItem item;
  final Future<void> Function(ActionItem updated) onSave;
  final Future<void> Function() onDelete;

  @override
  State<EditTaskSheet> createState() => _EditTaskSheetState();
}

class _EditTaskSheetState extends State<EditTaskSheet> {
  late final TextEditingController _titleController;
  late final TextEditingController _dueController;
  late final TextEditingController _tagController;
  late TaskPriority _priority;

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController(text: widget.item.title);
    _dueController = TextEditingController(text: widget.item.dueLabel ?? '');
    _tagController = TextEditingController(text: widget.item.tag ?? '');
    _priority = widget.item.priority;
  }

  @override
  void dispose() {
    _titleController.dispose();
    _dueController.dispose();
    _tagController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final title = _titleController.text.trim();
    if (title.isEmpty) return;
    final due = _dueController.text.trim();
    final tag = _tagController.text.trim().replaceAll('#', '').toLowerCase();

    await widget.onSave(
      widget.item.copyWith(
        title: title,
        dueLabel: due.isEmpty ? null : due,
        clearDueLabel: due.isEmpty,
        tag: tag.isEmpty ? null : tag,
        clearTag: tag.isEmpty,
        priority: _priority,
      ),
    );
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final palette = VoiceDropTheme.of(context);
    final viewInsets = MediaQuery.viewInsetsOf(context).bottom;
    final safeBottom = MediaQuery.viewPaddingOf(context).bottom;

    return Container(
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        border: Border(top: BorderSide(color: palette.hairline, width: 0.8)),
      ),
      padding: EdgeInsets.fromLTRB(
        20,
        12,
        20,
        (viewInsets > 0 ? viewInsets : safeBottom) + 18,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                  color: palette.tertiaryLabel.withValues(alpha: 0.4),
                  borderRadius: BorderRadius.circular(99),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Edit Action',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                Semantics(
                  button: true,
                  label: 'Delete action',
                  child: InkResponse(
                    onTap: () async {
                      await widget.onDelete();
                      if (context.mounted) Navigator.of(context).pop();
                    },
                    radius: 22,
                    child: SizedBox(
                      width: 44,
                      height: 44,
                      child: Icon(
                        CupertinoIcons.trash,
                        color: palette.accent,
                        size: 20,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _titleController,
              style: Theme.of(context).textTheme.bodyLarge,
              decoration: _inputDecoration(palette, 'Action title'),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _dueController,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: palette.label,
                        ),
                    decoration: _inputDecoration(palette, 'When (e.g. Today · 5 PM)'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TextField(
                    controller: _tagController,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: palette.label,
                        ),
                    decoration: _inputDecoration(palette, 'Tag (e.g. work)'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Text('Priority', style: Theme.of(context).textTheme.labelMedium),
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              child: CupertinoSlidingSegmentedControl<TaskPriority>(
                groupValue: _priority,
                backgroundColor: palette.elevatedSurface,
                thumbColor: palette.surface,
                onValueChanged: (value) {
                  if (value != null) setState(() => _priority = value);
                },
                children: const {
                  TaskPriority.high: Padding(
                    padding: EdgeInsets.symmetric(vertical: 8),
                    child: Text('Urgent'),
                  ),
                  TaskPriority.normal: Padding(
                    padding: EdgeInsets.symmetric(vertical: 8),
                    child: Text('Normal'),
                  ),
                  TaskPriority.low: Padding(
                    padding: EdgeInsets.symmetric(vertical: 8),
                    child: Text('Later'),
                  ),
                },
              ),
            ),
            if (widget.item.rawTranscript.isNotEmpty) ...[
              const SizedBox(height: 14),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: palette.elevatedSurface,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  'Voice clip: "${widget.item.rawTranscript}"',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        fontSize: 12,
                        color: palette.secondaryLabel,
                      ),
                ),
              ),
            ],
            const SizedBox(height: 18),
            SizedBox(
              width: double.infinity,
              height: 52,
              child: FilledButton(
                onPressed: _save,
                style: FilledButton.styleFrom(
                  backgroundColor: palette.label,
                  foregroundColor: palette.background,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                child: const Text(
                  'Save Changes',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  InputDecoration _inputDecoration(VoiceDropPalette palette, String hint) {
    return InputDecoration(
      hintText: hint,
      hintStyle: TextStyle(color: palette.tertiaryLabel, fontSize: 14),
      filled: true,
      fillColor: palette.elevatedSurface,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: palette.hairline),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: palette.hairline),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: palette.accent, width: 1.4),
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
    );
  }
}
