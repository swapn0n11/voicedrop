import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../models/action_item.dart';
import '../services/ai_task_refiner.dart';
import '../services/due_date_resolver.dart';
import '../services/local_task_parser.dart';
import '../services/notification_service.dart';
import '../services/task_repository.dart';
import '../services/voice_capture_service.dart';
import '../services/widget_sync_service.dart';

enum CapturePhase {
  idle,
  listening,
  processing,
}

class VoiceDropController extends ChangeNotifier {
  VoiceDropController({
    required this._repository,
    required this._voiceService,
    this._localParser = const LocalTaskParser(),
    this._dueDateResolver = const DueDateResolver(),
    this._notificationService,
    this._widgetSyncService,
    AiTaskRefiner? aiRefiner,
  }) : _aiRefiner = aiRefiner ?? AiTaskRefiner();

  static const int maxVoiceSeconds = 10;

  final TaskRepository _repository;
  final VoiceCaptureService _voiceService;
  final LocalTaskParser _localParser;
  final DueDateResolver _dueDateResolver;
  final NotificationService? _notificationService;
  final WidgetSyncService? _widgetSyncService;
  final AiTaskRefiner _aiRefiner;

  List<ActionItem> _tasks = [];
  VoiceSettings _settings = const VoiceSettings();
  TaskFilter _filter = TaskFilter.all;

  CapturePhase _phase = CapturePhase.idle;
  String _liveTranscript = '';
  double _soundLevel = 0.15;
  int _elapsedSeconds = 0;
  String? _bannerMessage;
  bool _isLoading = true;
  bool _showCompleted = true;

  Timer? _tickTimer;
  ActionItem? _recentlyDeleted;
  int? _recentlyDeletedIndex;
  bool _finalizedCurrentSession = false;

  List<ActionItem> get tasks => List.unmodifiable(_tasks);
  VoiceSettings get settings => _settings;
  TaskFilter get filter => _filter;
  CapturePhase get phase => _phase;
  String get liveTranscript => _liveTranscript;
  double get soundLevel => _soundLevel;
  int get elapsedSeconds => _elapsedSeconds;
  String? get bannerMessage => _bannerMessage;
  bool get isLoading => _isLoading;
  bool get showCompleted => _showCompleted;
  bool get canUndoDelete => _recentlyDeleted != null;

  int get pendingCount => _tasks.where((t) => !t.isDone).length;
  int get completedCount => _tasks.where((t) => t.isDone).length;
  int get urgentCount =>
      _tasks.where((t) => !t.isDone && t.priority == TaskPriority.high).length;

  List<ActionItem> get filteredPendingTasks {
    if (_filter == TaskFilter.done) return const [];
    return _tasks.where((t) {
      if (t.isDone) return false;
      return switch (_filter) {
        TaskFilter.all => true,
        TaskFilter.today => _isTodayItem(t),
        TaskFilter.urgent => t.priority == TaskPriority.high,
        TaskFilter.done => false,
      };
    }).toList();
  }

  List<ActionItem> get filteredCompletedTasks {
    if (_filter == TaskFilter.urgent) {
      return _tasks
          .where((t) => t.isDone && t.priority == TaskPriority.high)
          .toList();
    }
    if (_filter == TaskFilter.today) {
      return _tasks.where((t) => t.isDone && _isTodayItem(t)).toList();
    }
    return _tasks.where((t) => t.isDone).toList();
  }

  bool _isTodayItem(ActionItem item) {
    final due = item.dueLabel?.toLowerCase() ?? '';
    if (due.contains('today') ||
        due.contains('tonight') ||
        due.contains('this morning') ||
        due.contains('this afternoon') ||
        due.contains('this evening')) {
      return true;
    }
    final now = DateTime.now();
    return item.createdAt.year == now.year &&
        item.createdAt.month == now.month &&
        item.createdAt.day == now.day &&
        due.isEmpty;
  }

  Future<void> init() async {
    _isLoading = true;
    notifyListeners();

    final loadedTasks = await _repository.loadTasks();
    _tasks = [
      for (final task in loadedTasks)
        if (!task.isDone && task.dueLabel != null && task.scheduledAt == null)
          task.copyWith(scheduledAt: _dueDateResolver.resolve(task.dueLabel))
        else
          task,
    ];
    _settings = await _repository.loadSettings();
    await _notificationService?.initialize();
    Uri? pendingLaunchUri;
    await _widgetSyncService?.initialize(
      onWidgetLaunch: (uri) {
        if (_isLoading) {
          pendingLaunchUri = uri;
        } else {
          _handleWidgetUri(uri);
        }
      },
    );
    await _widgetSyncService?.syncTasks(_tasks);
    _isLoading = false;
    notifyListeners();

    if (pendingLaunchUri != null) {
      _handleWidgetUri(pendingLaunchUri!);
    }
  }

  void _handleWidgetUri(Uri uri) {
    if (uri.scheme == 'voicedrop' && uri.host == 'capture') {
      Future.microtask(startVoiceDump);
    }
  }

  void setFilter(TaskFilter filter) {
    if (_filter == filter) return;
    _triggerSelectionHaptic();
    _filter = filter;
    notifyListeners();
  }

  void toggleShowCompleted() {
    _triggerSelectionHaptic();
    _showCompleted = !_showCompleted;
    notifyListeners();
  }

  void clearBanner() {
    if (_bannerMessage == null) return;
    _bannerMessage = null;
    notifyListeners();
  }

  Future<void> startVoiceDump() async {
    if (_phase != CapturePhase.idle) return;
    _bannerMessage = null;
    _finalizedCurrentSession = false;

    final ready = await _voiceService.initialize(
      onError: _handleSpeechError,
      onStatus: _handleSpeechStatus,
    );

    if (!ready) {
      _bannerMessage =
          'Microphone speech recognition is unavailable here — use Quick Type or Sample Dump to test.';
      notifyListeners();
      return;
    }

    _triggerHeavyHaptic();
    _phase = CapturePhase.listening;
    _liveTranscript = '';
    _soundLevel = 0.2;
    _elapsedSeconds = 0;
    notifyListeners();

    _tickTimer?.cancel();
    _tickTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_phase != CapturePhase.listening) {
        timer.cancel();
        return;
      }
      _elapsedSeconds += 1;
      notifyListeners();
      if (_elapsedSeconds >= maxVoiceSeconds) {
        stopAndProcessVoiceDump();
      }
    });

    await _voiceService.startListening(
      onResult: (words, isFinal) {
        _liveTranscript = words;
        notifyListeners();
        if (isFinal && _phase == CapturePhase.listening) {
          stopAndProcessVoiceDump();
        }
      },
      onSoundLevel: (level) {
        _soundLevel = level;
        notifyListeners();
      },
    );
  }

  Future<void> stopAndProcessVoiceDump() async {
    if (_phase != CapturePhase.listening || _finalizedCurrentSession) return;
    _finalizedCurrentSession = true;
    _tickTimer?.cancel();
    _triggerMediumHaptic();

    await _voiceService.stopListening();

    final transcript = _liveTranscript.trim();
    if (transcript.isEmpty) {
      _phase = CapturePhase.idle;
      _bannerMessage = 'No speech detected. Hold to speak or tap the keyboard icon.';
      notifyListeners();
      return;
    }

    await _processTranscript(transcript);
  }

  Future<void> cancelVoiceDump() async {
    _tickTimer?.cancel();
    _finalizedCurrentSession = true;
    await _voiceService.cancelListening();
    _phase = CapturePhase.idle;
    _liveTranscript = '';
    _elapsedSeconds = 0;
    notifyListeners();
  }

  void _handleSpeechError(String message) {
    if (_phase == CapturePhase.listening) {
      _tickTimer?.cancel();
      if (_liveTranscript.trim().isNotEmpty) {
        stopAndProcessVoiceDump();
      } else {
        _phase = CapturePhase.idle;
        _bannerMessage = 'Speech paused ($message). Try again or use Quick Type.';
        notifyListeners();
      }
    }
  }

  void _handleSpeechStatus(String status) {
    if ((status == 'done' || status == 'notListening') &&
        _phase == CapturePhase.listening &&
        !_finalizedCurrentSession) {
      if (_liveTranscript.trim().isNotEmpty) {
        stopAndProcessVoiceDump();
      }
    }
  }

  Future<int> submitTranscript(String transcript) async {
    return _processTranscript(transcript);
  }

  Future<int> loadSampleVoiceDump() async {
    const sample =
        'Uh remind me to call Maya tomorrow at 3pm, also pick up coffee beans and oat milk today, and urgent fix the billing webhook before 6pm';
    return _processTranscript(sample);
  }

  Future<int> _processTranscript(String rawTranscript) async {
    final trimmed = rawTranscript.trim();
    if (trimmed.isEmpty) {
      _phase = CapturePhase.idle;
      notifyListeners();
      return 0;
    }

    _phase = CapturePhase.processing;
    _liveTranscript = trimmed;
    notifyListeners();

    List<ActionItem> parsed = const [];
    String? notice;

    if (_settings.aiEnabled && _settings.hasApiKey) {
      try {
        final key = await _repository.loadApiKey(_settings.provider);
        if (key != null && key.trim().isNotEmpty) {
          parsed = await _aiRefiner.refine(
            transcript: trimmed,
            provider: _settings.provider,
            apiKey: key,
          );
        }
      } catch (e) {
        notice = 'AI cleanup fell back to offline parser ($e).';
      }
    }

    if (parsed.isEmpty) {
      parsed = _localParser.parse(trimmed);
    } else {
      parsed = [
        for (final item in parsed)
          item.copyWith(
            scheduledAt: _dueDateResolver.resolve(item.dueLabel),
          ),
      ];
    }

    if (parsed.isEmpty) {
      _phase = CapturePhase.idle;
      _liveTranscript = '';
      _bannerMessage = 'Could not extract an action from that clip.';
      notifyListeners();
      return 0;
    }

    _tasks = [...parsed, ..._tasks];
    await _repository.saveTasks(_tasks);
    await _syncSideEffectsForAdded(parsed);

    _phase = CapturePhase.idle;
    _liveTranscript = '';
    _elapsedSeconds = 0;
    _bannerMessage = notice;
    _triggerSuccessHaptic();
    notifyListeners();
    return parsed.length;
  }

  Future<void> _syncSideEffectsForAdded(List<ActionItem> added) async {
    await _widgetSyncService?.syncTasks(_tasks);
    if (!_settings.notificationsEnabled) return;
    final hasReminders = added.any((t) => t.scheduledAt != null);
    if (hasReminders) {
      final granted = await _notificationService?.requestPermission() ?? true;
      if (granted) {
        for (final item in added) {
          await _notificationService?.scheduleForTask(item);
        }
      }
    }
  }

  Future<void> toggleTaskDone(String id) async {
    final idx = _tasks.indexWhere((t) => t.id == id);
    if (idx == -1) return;

    _triggerSelectionHaptic();
    final current = _tasks[idx];
    final nextDone = !current.isDone;
    final updated = current.copyWith(
      isDone: nextDone,
      completedAt: nextDone ? DateTime.now() : null,
      clearCompletedAt: !nextDone,
    );
    _tasks = List<ActionItem>.from(_tasks)..[idx] = updated;
    await _repository.saveTasks(_tasks);
    await _widgetSyncService?.syncTasks(_tasks);
    if (nextDone) {
      await _notificationService?.cancelForTask(id);
    } else if (_settings.notificationsEnabled) {
      await _notificationService?.scheduleForTask(updated);
    }
    notifyListeners();
  }

  Future<void> updateTask(ActionItem updated) async {
    final idx = _tasks.indexWhere((t) => t.id == updated.id);
    if (idx == -1) return;
    final resolvedSchedule = _dueDateResolver.resolve(updated.dueLabel);
    final normalized = updated.copyWith(
      scheduledAt: resolvedSchedule,
      clearScheduledAt: resolvedSchedule == null,
    );
    _tasks = List<ActionItem>.from(_tasks)..[idx] = normalized;
    await _repository.saveTasks(_tasks);
    await _widgetSyncService?.syncTasks(_tasks);
    if (_settings.notificationsEnabled) {
      await _notificationService?.scheduleForTask(normalized);
    }
    notifyListeners();
  }

  Future<ActionItem?> deleteTask(String id) async {
    final idx = _tasks.indexWhere((t) => t.id == id);
    if (idx == -1) return null;

    _triggerMediumHaptic();
    final removed = _tasks[idx];
    _recentlyDeleted = removed;
    _recentlyDeletedIndex = idx;
    _tasks = List<ActionItem>.from(_tasks)..removeAt(idx);
    await _repository.saveTasks(_tasks);
    await _widgetSyncService?.syncTasks(_tasks);
    await _notificationService?.cancelForTask(id);
    notifyListeners();
    return removed;
  }

  Future<void> undoDelete() async {
    final item = _recentlyDeleted;
    final idx = _recentlyDeletedIndex;
    if (item == null) return;

    final insertAt = (idx ?? 0).clamp(0, _tasks.length);
    _tasks = List<ActionItem>.from(_tasks)..insert(insertAt, item);
    _recentlyDeleted = null;
    _recentlyDeletedIndex = null;
    await _repository.saveTasks(_tasks);
    await _widgetSyncService?.syncTasks(_tasks);
    if (_settings.notificationsEnabled) {
      await _notificationService?.scheduleForTask(item);
    }
    notifyListeners();
  }

  Future<void> clearCompleted() async {
    _triggerMediumHaptic();
    final completedIds = _tasks.where((t) => t.isDone).map((t) => t.id).toList();
    _tasks = _tasks.where((t) => !t.isDone).toList();
    await _repository.saveTasks(_tasks);
    await _widgetSyncService?.syncTasks(_tasks);
    for (final id in completedIds) {
      await _notificationService?.cancelForTask(id);
    }
    notifyListeners();
  }

  Future<void> updateSettings({
    bool? aiEnabled,
    AiProvider? provider,
    bool? hapticsEnabled,
    bool? notificationsEnabled,
    String? newApiKey,
    bool clearApiKey = false,
  }) async {
    final targetProvider = provider ?? _settings.provider;
    if (clearApiKey) {
      await _repository.deleteApiKey(targetProvider);
    } else if (newApiKey != null && newApiKey.trim().isNotEmpty) {
      await _repository.saveApiKey(targetProvider, newApiKey.trim());
    }

    final storedKey = await _repository.loadApiKey(targetProvider);
    final hasKey = storedKey != null && storedKey.trim().isNotEmpty;

    _settings = _settings.copyWith(
      aiEnabled: aiEnabled,
      provider: targetProvider,
      hapticsEnabled: hapticsEnabled,
      notificationsEnabled: notificationsEnabled,
      hasApiKey: hasKey,
    );
    await _repository.saveSettings(_settings);
    if (notificationsEnabled != null) {
      if (notificationsEnabled) {
        await _notificationService?.requestPermission();
      }
      await _notificationService?.syncAll(
        _tasks,
        enabled: _settings.notificationsEnabled,
      );
    }
    notifyListeners();
  }

  Future<void> sendTestNotification() async {
    await _notificationService?.sendImmediateTest();
  }

  Future<String?> loadCurrentProviderApiKey() =>
      _repository.loadApiKey(_settings.provider);

  void _triggerSelectionHaptic() {
    if (_settings.hapticsEnabled) HapticFeedback.selectionClick();
  }

  void _triggerMediumHaptic() {
    if (_settings.hapticsEnabled) HapticFeedback.mediumImpact();
  }

  void _triggerHeavyHaptic() {
    if (_settings.hapticsEnabled) HapticFeedback.heavyImpact();
  }

  void _triggerSuccessHaptic() {
    if (_settings.hapticsEnabled) HapticFeedback.lightImpact();
  }

  @override
  void dispose() {
    _tickTimer?.cancel();
    _widgetSyncService?.dispose();
    _aiRefiner.dispose();
    super.dispose();
  }
}
