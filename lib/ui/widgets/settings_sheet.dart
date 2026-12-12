import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../../models/action_item.dart';
import '../../state/voicedrop_controller.dart';
import '../../theme/voicedrop_theme.dart';

class SettingsSheet extends StatefulWidget {
  const SettingsSheet({
    super.key,
    required this.controller,
  });

  final VoiceDropController controller;

  @override
  State<SettingsSheet> createState() => _SettingsSheetState();
}

class _SettingsSheetState extends State<SettingsSheet> {
  final _apiKeyController = TextEditingController();
  late bool _aiEnabled;
  late AiProvider _provider;
  late bool _hapticsEnabled;
  late bool _notificationsEnabled;
  bool _obscureKey = true;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final settings = widget.controller.settings;
    _aiEnabled = settings.aiEnabled;
    _provider = settings.provider;
    _hapticsEnabled = settings.hapticsEnabled;
    _notificationsEnabled = settings.notificationsEnabled;
    _loadExistingKey();
  }

  Future<void> _loadExistingKey() async {
    final existing = await widget.controller.loadCurrentProviderApiKey();
    if (mounted && existing != null && existing.isNotEmpty) {
      _apiKeyController.text = existing;
    }
  }

  @override
  void dispose() {
    _apiKeyController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    final rawKey = _apiKeyController.text.trim();
    await widget.controller.updateSettings(
      aiEnabled: _aiEnabled,
      provider: _provider,
      hapticsEnabled: _hapticsEnabled,
      notificationsEnabled: _notificationsEnabled,
      newApiKey: rawKey.isNotEmpty ? rawKey : null,
      clearApiKey: rawKey.isEmpty,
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
                    'Voice Engine & Preferences',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                Semantics(
                  button: true,
                  label: 'Close settings',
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
            const SizedBox(height: 10),
            Container(
              decoration: BoxDecoration(
                color: palette.elevatedSurface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: palette.hairline),
              ),
              child: Column(
                children: [
                  SwitchListTile.adaptive(
                    value: _aiEnabled,
                    activeTrackColor: palette.accent,
                    activeThumbColor: Colors.white,
                    onChanged: (value) => setState(() => _aiEnabled = value),
                    title: const Text('AI Smart Cleanup'),
                    subtitle: const Text(
                      'Uses your API key when online; falls back to offline parser automatically.',
                    ),
                  ),
                  Divider(height: 1, color: palette.hairline),
                  SwitchListTile.adaptive(
                    value: _hapticsEnabled,
                    activeTrackColor: palette.success,
                    activeThumbColor: Colors.white,
                    onChanged: (value) =>
                        setState(() => _hapticsEnabled = value),
                    title: const Text('Tactile Haptics'),
                    subtitle: const Text(
                      'Subtle feedback on hold-to-talk and task completion.',
                    ),
                  ),
                  Divider(height: 1, color: palette.hairline),
                  SwitchListTile.adaptive(
                    value: _notificationsEnabled,
                    activeTrackColor: palette.success,
                    activeThumbColor: Colors.white,
                    onChanged: (value) =>
                        setState(() => _notificationsEnabled = value),
                    title: const Text('Due Time Reminders'),
                    subtitle: const Text(
                      'Schedule local alerts when a voice dump includes a time.',
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              height: 46,
              child: OutlinedButton.icon(
                onPressed: () async {
                  await widget.controller.sendTestNotification();
                },
                style: OutlinedButton.styleFrom(
                  foregroundColor: palette.label,
                  side: BorderSide(color: palette.hairline),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                icon: Icon(
                  CupertinoIcons.bell,
                  size: 17,
                  color: palette.accent,
                ),
                label: const Text('Send Test Reminder Notification'),
              ),
            ),
            if (_aiEnabled) ...[
              const SizedBox(height: 16),
              Text('AI Provider', style: Theme.of(context).textTheme.labelMedium),
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: CupertinoSlidingSegmentedControl<AiProvider>(
                  groupValue: _provider,
                  backgroundColor: palette.elevatedSurface,
                  thumbColor: palette.surface,
                  onValueChanged: (value) async {
                    if (value == null) return;
                    setState(() => _provider = value);
                    await widget.controller.updateSettings(provider: value);
                    final key =
                        await widget.controller.loadCurrentProviderApiKey();
                    if (mounted) {
                      _apiKeyController.text = key ?? '';
                    }
                  },
                  children: const {
                    AiProvider.gemini: Padding(
                      padding: EdgeInsets.symmetric(vertical: 8),
                      child: Text('Gemini 2.5 Flash'),
                    ),
                    AiProvider.openai: Padding(
                      padding: EdgeInsets.symmetric(vertical: 8),
                      child: Text('OpenAI GPT-4o mini'),
                    ),
                  },
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _apiKeyController,
                obscureText: _obscureKey,
                autocorrect: false,
                enableSuggestions: false,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: palette.label,
                    ),
                decoration: InputDecoration(
                  hintText: _provider == AiProvider.gemini
                      ? 'Paste Gemini API key (stored in Keychain/Keystore)'
                      : 'Paste OpenAI API key (stored in Keychain/Keystore)',
                  hintStyle:
                      TextStyle(color: palette.tertiaryLabel, fontSize: 13),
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
                  suffixIcon: IconButton(
                    icon: Icon(
                      _obscureKey
                          ? CupertinoIcons.eye
                          : CupertinoIcons.eye_slash,
                      size: 20,
                    ),
                    onPressed: () => setState(() => _obscureKey = !_obscureKey),
                  ),
                ),
              ),
            ],
            const SizedBox(height: 18),
            SizedBox(
              width: double.infinity,
              height: 52,
              child: FilledButton(
                onPressed: _saving ? null : _save,
                style: FilledButton.styleFrom(
                  backgroundColor: palette.label,
                  foregroundColor: palette.background,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                child: _saving
                    ? CupertinoActivityIndicator(color: palette.background)
                    : const Text(
                        'Save Preferences',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
