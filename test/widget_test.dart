import 'package:flutter/cupertino.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:voicedrop/main.dart';
import 'package:voicedrop/models/action_item.dart';
import 'package:voicedrop/services/notification_service.dart';
import 'package:voicedrop/services/task_repository.dart';
import 'package:voicedrop/services/voice_capture_service.dart';
import 'package:voicedrop/services/widget_sync_service.dart';
import 'package:voicedrop/state/voicedrop_controller.dart';

class _InMemoryTaskRepository implements TaskRepository {
  List<ActionItem> _tasks = [];
  VoiceSettings _settings = const VoiceSettings();
  final Map<AiProvider, String> _keys = {};

  @override
  Future<void> deleteApiKey(AiProvider provider) async =>
      _keys.remove(provider);

  @override
  Future<String?> loadApiKey(AiProvider provider) async => _keys[provider];

  @override
  Future<VoiceSettings> loadSettings() async => _settings;

  @override
  Future<List<ActionItem>> loadTasks() async => List.of(_tasks);

  @override
  Future<void> saveApiKey(AiProvider provider, String apiKey) async =>
      _keys[provider] = apiKey;

  @override
  Future<void> saveSettings(VoiceSettings settings) async =>
      _settings = settings;

  @override
  Future<void> saveTasks(List<ActionItem> tasks) async =>
      _tasks = List.of(tasks);
}

class _FakeVoiceCaptureService implements VoiceCaptureService {
  bool _listening = false;
  void Function(String words, bool isFinal)? _onResult;

  @override
  bool get isListening => _listening;

  @override
  Future<void> cancelListening() async {
    _listening = false;
  }

  @override
  Future<bool> initialize({
    required void Function(String message) onError,
    required void Function(String status) onStatus,
  }) async =>
      true;

  @override
  Future<void> startListening({
    required void Function(String words, bool isFinal) onResult,
    required void Function(double normalizedLevel) onSoundLevel,
  }) async {
    _listening = true;
    _onResult = onResult;
  }

  void emitWords(String words, {bool isFinal = false}) {
    _onResult?.call(words, isFinal);
  }

  @override
  Future<void> stopListening() async {
    _listening = false;
  }
}

class _FakeNotificationService implements NotificationService {
  final List<String> scheduledIds = [];
  final List<String> cancelledIds = [];
  int testNotificationCount = 0;

  @override
  Future<void> cancelForTask(String id) async {
    cancelledIds.add(id);
  }

  @override
  Future<void> initialize() async {}

  @override
  Future<bool> requestPermission() async => true;

  @override
  Future<void> scheduleForTask(ActionItem item) async {
    if (item.scheduledAt != null && !item.isDone) {
      scheduledIds.add(item.id);
    }
  }

  @override
  Future<void> sendImmediateTest({
    String title = 'VoiceDrop Reminder Active',
    String body = 'Your voice-captured reminders will alert right on time.',
  }) async {
    testNotificationCount += 1;
  }

  @override
  Future<void> syncAll(List<ActionItem> items, {required bool enabled}) async {}
}

class _FakeWidgetSyncService implements WidgetSyncService {
  int syncCount = 0;
  List<ActionItem> lastSynced = [];

  @override
  void dispose() {}

  @override
  Future<void> initialize({required void Function(Uri uri) onWidgetLaunch}) async {}

  @override
  Future<void> syncTasks(List<ActionItem> tasks) async {
    syncCount += 1;
    lastSynced = List.of(tasks);
  }
}

void main() {
  testWidgets('Sample dump populates actions and supports completion & filter',
      (WidgetTester tester) async {
    final repo = _InMemoryTaskRepository();
    final voice = _FakeVoiceCaptureService();
    final controller = VoiceDropController(
      repository: repo,
      voiceService: voice,
    );
    await controller.init();

    await tester.pumpWidget(VoiceDropApp(controller: controller));
    await tester.pumpAndSettle();

    expect(find.text('VoiceDrop'), findsOneWidget);
    expect(find.text('Try Sample Dump'), findsOneWidget);

    await tester.tap(find.text('Try Sample Dump'));
    await tester.pumpAndSettle();

    expect(find.text('Call Maya'), findsOneWidget);
    expect(find.text('Pick up coffee beans and oat milk'), findsOneWidget);
    expect(find.text('Fix the billing webhook'), findsOneWidget);
    expect(find.text('Inbox (3)'), findsOneWidget);

    // Filter to Urgent only.
    await tester.tap(find.text('Urgent (1)'));
    await tester.pumpAndSettle();
    expect(find.text('Fix the billing webhook'), findsOneWidget);
    expect(find.text('Call Maya'), findsNothing);

    // Switch back to Inbox and complete a task via its Semantics button.
    await tester.tap(find.text('Inbox (3)'));
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel('Complete Call Maya'));
    await tester.pumpAndSettle();

    expect(find.text('Inbox (2)'), findsOneWidget);
    expect(find.text('Done (1)'), findsOneWidget);
  });

  testWidgets('Voice capture live transcript converts into tasks on stop',
      (WidgetTester tester) async {
    final repo = _InMemoryTaskRepository();
    final voice = _FakeVoiceCaptureService();
    final controller = VoiceDropController(
      repository: repo,
      voiceService: voice,
    );
    await controller.init();

    await tester.pumpWidget(VoiceDropApp(controller: controller));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Hold or tap to dump'));
    await tester.pump();

    voice.emitWords('Email Alex tomorrow and buy espresso beans');
    await tester.pump();
    expect(
      find.text('Email Alex tomorrow and buy espresso beans'),
      findsOneWidget,
    );

    await tester.tap(find.byIcon(CupertinoIcons.stop_fill));
    await tester.pumpAndSettle();

    expect(find.text('Email Alex'), findsOneWidget);
    expect(find.text('Buy espresso beans'), findsOneWidget);
  });

  testWidgets('Controller schedules notifications and syncs home widget',
      (WidgetTester tester) async {
    final repo = _InMemoryTaskRepository();
    final voice = _FakeVoiceCaptureService();
    final notifications = _FakeNotificationService();
    final widgetSync = _FakeWidgetSyncService();
    final controller = VoiceDropController(
      repository: repo,
      voiceService: voice,
      notificationService: notifications,
      widgetSyncService: widgetSync,
    );
    await controller.init();

    await controller.submitTranscript('Call Maya tomorrow at 3pm');
    expect(notifications.scheduledIds, hasLength(1));
    expect(widgetSync.lastSynced, hasLength(1));

    final taskId = controller.tasks.first.id;
    await controller.toggleTaskDone(taskId);
    expect(notifications.cancelledIds, contains(taskId));

    await controller.sendTestNotification();
    expect(notifications.testNotificationCount, 1);
  });
}
