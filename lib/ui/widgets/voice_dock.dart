import 'dart:ui';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../../state/voicedrop_controller.dart';
import '../../theme/voicedrop_theme.dart';

class VoiceDock extends StatelessWidget {
  const VoiceDock({
    super.key,
    required this.phase,
    required this.liveTranscript,
    required this.soundLevel,
    required this.elapsedSeconds,
    required this.aiModeActive,
    required this.onHoldStart,
    required this.onHoldEnd,
    required this.onTapMic,
    required this.onCancelListening,
    required this.onOpenQuickType,
  });

  final CapturePhase phase;
  final String liveTranscript;
  final double soundLevel;
  final int elapsedSeconds;
  final bool aiModeActive;
  final VoidCallback onHoldStart;
  final VoidCallback onHoldEnd;
  final VoidCallback onTapMic;
  final VoidCallback onCancelListening;
  final VoidCallback onOpenQuickType;

  @override
  Widget build(BuildContext context) {
    final palette = VoiceDropTheme.of(context);
    final bottomPadding = MediaQuery.viewPaddingOf(context).bottom;
    final isListening = phase == CapturePhase.listening;
    final isProcessing = phase == CapturePhase.processing;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 220),
          switchInCurve: Curves.easeOutCubic,
          switchOutCurve: Curves.easeInCubic,
          child: (isListening || isProcessing)
              ? Padding(
                  key: const ValueKey('transcript_card'),
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
                  child: _TranscriptPreviewCard(
                    isListening: isListening,
                    isProcessing: isProcessing,
                    transcript: liveTranscript,
                    soundLevel: soundLevel,
                    elapsedSeconds: elapsedSeconds,
                    onCancel: onCancelListening,
                  ),
                )
              : const SizedBox.shrink(key: ValueKey('empty_card')),
        ),
        ClipRect(
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
            child: Container(
              width: double.infinity,
              decoration: BoxDecoration(
                color: palette.frostedDock,
                border: Border(
                  top: BorderSide(color: palette.hairline, width: 0.7),
                ),
              ),
              padding: EdgeInsets.fromLTRB(16, 12, 16, bottomPadding + 12),
              child: Row(
                children: [
                  _DockIconButton(
                    icon: CupertinoIcons.keyboard,
                    tooltip: 'Quick type dump',
                    onTap: isListening || isProcessing ? null : onOpenQuickType,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _HoldToTalkPill(
                      phase: phase,
                      soundLevel: soundLevel,
                      elapsedSeconds: elapsedSeconds,
                      aiModeActive: aiModeActive,
                      onHoldStart: onHoldStart,
                      onHoldEnd: onHoldEnd,
                      onTapMic: onTapMic,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _TranscriptPreviewCard extends StatelessWidget {
  const _TranscriptPreviewCard({
    required this.isListening,
    required this.isProcessing,
    required this.transcript,
    required this.soundLevel,
    required this.elapsedSeconds,
    required this.onCancel,
  });

  final bool isListening;
  final bool isProcessing;
  final String transcript;
  final double soundLevel;
  final int elapsedSeconds;
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) {
    final palette = VoiceDropTheme.of(context);
    final remaining =
        (VoiceDropController.maxVoiceSeconds - elapsedSeconds).clamp(0, 10);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 12, 10, 14),
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isListening
              ? palette.accent.withValues(alpha: 0.45)
              : palette.hairline,
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.16),
            blurRadius: 24,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              _WaveformBars(level: soundLevel, active: isListening),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  isProcessing
                      ? 'Turning voice into actions...'
                      : 'Listening · ${remaining}s left',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: isListening ? palette.accent : palette.secondaryLabel,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
              if (isListening)
                Semantics(
                  button: true,
                  label: 'Cancel recording',
                  child: InkResponse(
                    onTap: onCancel,
                    radius: 22,
                    child: SizedBox(
                      width: 44,
                      height: 44,
                      child: Icon(
                        CupertinoIcons.xmark_circle_fill,
                        size: 20,
                        color: palette.tertiaryLabel,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            transcript.isEmpty
                ? 'Speak naturally: "Call Alex tomorrow at 3, grab coffee..."'
                : transcript,
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                  color: transcript.isEmpty
                      ? palette.tertiaryLabel
                      : palette.label,
                ),
          ),
        ],
      ),
    );
  }
}

class _WaveformBars extends StatelessWidget {
  const _WaveformBars({required this.level, required this.active});

  final double level;
  final bool active;

  @override
  Widget build(BuildContext context) {
    final palette = VoiceDropTheme.of(context);
    const multipliers = [0.45, 0.85, 1.0, 0.7, 0.5];
    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        for (var i = 0; i < multipliers.length; i++)
          AnimatedContainer(
            duration: const Duration(milliseconds: 110),
            margin: const EdgeInsets.symmetric(horizontal: 1.5),
            width: 3,
            height: active ? (6 + (16 * level * multipliers[i])).clamp(5, 22) : 6,
            decoration: BoxDecoration(
              color: active ? palette.accent : palette.tertiaryLabel,
              borderRadius: BorderRadius.circular(99),
            ),
          ),
      ],
    );
  }
}

class _HoldToTalkPill extends StatelessWidget {
  const _HoldToTalkPill({
    required this.phase,
    required this.soundLevel,
    required this.elapsedSeconds,
    required this.aiModeActive,
    required this.onHoldStart,
    required this.onHoldEnd,
    required this.onTapMic,
  });

  final CapturePhase phase;
  final double soundLevel;
  final int elapsedSeconds;
  final bool aiModeActive;
  final VoidCallback onHoldStart;
  final VoidCallback onHoldEnd;
  final VoidCallback onTapMic;

  @override
  Widget build(BuildContext context) {
    final palette = VoiceDropTheme.of(context);
    final isListening = phase == CapturePhase.listening;
    final isProcessing = phase == CapturePhase.processing;

    return Semantics(
      button: true,
      label: isListening
          ? 'Release or tap to finish voice dump'
          : 'Hold or tap to capture a 10-second voice dump',
      child: GestureDetector(
        onLongPressStart: isProcessing ? null : (_) => onHoldStart(),
        onLongPressEnd: isProcessing ? null : (_) => onHoldEnd(),
        onTap: isProcessing ? null : onTapMic,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOutCubic,
          height: 58,
          decoration: BoxDecoration(
            color: isListening
                ? palette.accent
                : (isProcessing ? palette.elevatedSurface : palette.label),
            borderRadius: BorderRadius.circular(29),
            boxShadow: [
              if (isListening)
                BoxShadow(
                  color: palette.accent.withValues(alpha: 0.32 + soundLevel * 0.2),
                  blurRadius: 20 + soundLevel * 12,
                  spreadRadius: 1,
                ),
            ],
          ),
          padding: const EdgeInsets.symmetric(horizontal: 18),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (isProcessing)
                CupertinoActivityIndicator(color: palette.label)
              else
                Icon(
                  isListening
                      ? CupertinoIcons.stop_fill
                      : CupertinoIcons.mic_fill,
                  size: 20,
                  color: isListening ? Colors.white : palette.background,
                ),
              const SizedBox(width: 10),
              Flexible(
                child: Text(
                  isProcessing
                      ? 'Extracting tasks...'
                      : isListening
                          ? 'Tap or release · ${VoiceDropController.maxVoiceSeconds - elapsedSeconds}s'
                          : 'Hold or tap to dump',
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    letterSpacing: -0.2,
                    color: isProcessing
                        ? palette.label
                        : (isListening ? Colors.white : palette.background),
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
              if (!isListening && !isProcessing && aiModeActive) ...[
                const SizedBox(width: 8),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                  decoration: BoxDecoration(
                    color: palette.background.withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(99),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        CupertinoIcons.sparkles,
                        size: 11,
                        color: palette.background,
                      ),
                      const SizedBox(width: 3),
                      Text(
                        'AI',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: palette.background,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _DockIconButton extends StatelessWidget {
  const _DockIconButton({
    required this.icon,
    required this.tooltip,
    required this.onTap,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final palette = VoiceDropTheme.of(context);
    return Semantics(
      button: true,
      label: tooltip,
      child: Material(
        color: palette.surface,
        borderRadius: BorderRadius.circular(29),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(29),
          child: Container(
            width: 58,
            height: 58,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(29),
              border: Border.all(color: palette.hairline, width: 0.9),
            ),
            child: Icon(
              icon,
              size: 22,
              color: onTap == null ? palette.tertiaryLabel : palette.label,
            ),
          ),
        ),
      ),
    );
  }
}
