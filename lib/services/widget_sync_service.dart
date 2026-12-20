import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:home_widget/home_widget.dart';

import '../models/action_item.dart';

abstract class WidgetSyncService {
  Future<void> initialize({required void Function(Uri uri) onWidgetLaunch});
  Future<void> syncTasks(List<ActionItem> tasks);
  void dispose();
}

class HomeWidgetSyncService implements WidgetSyncService {
  static const _androidProviderName = 'VoiceDropWidgetProvider';
  static const _iOSWidgetName = 'VoiceDropWidget';
  static const _appGroupId = 'group.com.chrysaorlabs.voicedrop';

  StreamSubscription<Uri?>? _clickSub;

  bool get _isMobile =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  @override
  Future<void> initialize({
    required void Function(Uri uri) onWidgetLaunch,
  }) async {
    if (!_isMobile) return;
    try {
      await HomeWidget.setAppGroupId(_appGroupId);
      final initialUri = await HomeWidget.initiallyLaunchedFromHomeWidget();
      if (initialUri != null) {
        onWidgetLaunch(initialUri);
      }
      _clickSub = HomeWidget.widgetClicked.listen((uri) {
        if (uri != null) onWidgetLaunch(uri);
      });
    } catch (_) {
      // Widget bridge is optional when running in unsupported hosts/tests.
    }
  }

  @override
  Future<void> syncTasks(List<ActionItem> tasks) async {
    if (!_isMobile) return;
    final pending = tasks.where((t) => !t.isDone).toList();
    try {
      await HomeWidget.saveWidgetData<int>('pending_count', pending.length);
      for (var i = 0; i < 3; i++) {
        final index = i + 1;
        if (i < pending.length) {
          final item = pending[i];
          await HomeWidget.saveWidgetData<String>('task_$index', item.title);
          final metaParts = <String>[
            if (item.priority == TaskPriority.high) 'Urgent',
            if (item.dueLabel != null) item.dueLabel!,
            if (item.tag != null) '#${item.tag}',
          ];
          await HomeWidget.saveWidgetData<String>(
            'task_${index}_meta',
            metaParts.join(' · '),
          );
        } else {
          await HomeWidget.saveWidgetData<String>('task_$index', '');
          await HomeWidget.saveWidgetData<String>('task_${index}_meta', '');
        }
      }
      await HomeWidget.updateWidget(
        androidName: _androidProviderName,
        iOSName: _iOSWidgetName,
      );
    } catch (_) {
      // Ignore if widget provider is not pinned yet.
    }
  }

  @override
  void dispose() {
    _clickSub?.cancel();
  }
}
