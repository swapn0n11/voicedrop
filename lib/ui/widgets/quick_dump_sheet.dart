import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../../theme/voicedrop_theme.dart';

class QuickDumpSheet extends StatefulWidget {
  const QuickDumpSheet({
    super.key,
    required this.onSubmit,
  });

  final Future<int> Function(String transcript) onSubmit;

  @override
  State<QuickDumpSheet> createState() => _QuickDumpSheetState();
}

class _QuickDumpSheetState extends State<QuickDumpSheet> {
  final _textController = TextEditingController();
  bool _submitting = false;

  static const _samplePrompts = [
    'Call Sarah tomorrow at 4pm and grab oat milk today',
    'Urgent fix invoice export before 5pm, also book dentist next week',
    'Buy running shoes and reply to Sam email tonight',
  ];

  @override
  void dispose() {
    _textController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final text = _textController.text.trim();
    if (text.isEmpty || _submitting) return;
    setState(() => _submitting = true);
    await widget.onSubmit(text);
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
                  'Quick Brain Dump',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
              Semantics(
                button: true,
                label: 'Close quick dump',
                child: InkResponse(
                  onTap: () => Navigator.of(context).pop(),
                  radius: 22,
                  child: SizedBox(
                    width: 44,
                    height: 44,
                    child: Icon(
                      CupertinoIcons.xmark_circle_fill,
                      color: palette.tertiaryLabel,
                      size: 24,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _textController,
            autofocus: true,
            minLines: 3,
            maxLines: 5,
            textInputAction: TextInputAction.done,
            onSubmitted: (_) => _submit(),
            style: Theme.of(context).textTheme.bodyLarge,
            decoration: InputDecoration(
              hintText:
                  'Type or paste a messy thought — e.g. "Uh remind me to call Alex tomorrow at 3pm and grab coffee today"',
              hintStyle: Theme.of(context)
                  .textTheme
                  .bodyMedium
                  ?.copyWith(color: palette.tertiaryLabel),
              filled: true,
              fillColor: palette.elevatedSurface,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: BorderSide(color: palette.hairline),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: BorderSide(color: palette.hairline),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: BorderSide(color: palette.accent, width: 1.4),
              ),
              contentPadding: const EdgeInsets.all(14),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'Try a sample ramble:',
            style: Theme.of(context).textTheme.labelMedium,
          ),
          const SizedBox(height: 8),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (final sample in _samplePrompts)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ActionChip(
                      label: Text(
                        sample,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      backgroundColor: palette.elevatedSurface,
                      side: BorderSide(color: palette.hairline),
                      labelStyle: TextStyle(
                        fontSize: 12,
                        color: palette.secondaryLabel,
                      ),
                      onPressed: () {
                        _textController.text = sample;
                        _textController.selection = TextSelection.fromPosition(
                          TextPosition(offset: sample.length),
                        );
                      },
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            height: 52,
            child: FilledButton(
              onPressed: _submitting ? null : _submit,
              style: FilledButton.styleFrom(
                backgroundColor: palette.accent,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
              child: _submitting
                  ? const CupertinoActivityIndicator(color: Colors.white)
                  : const Text(
                      'Extract Action Items',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
            ),
          ),
        ],
      ),
    );
  }
}
