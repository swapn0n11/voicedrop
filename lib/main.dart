import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'services/notification_service.dart';
import 'services/task_repository.dart';
import 'services/voice_capture_service.dart';
import 'services/widget_sync_service.dart';
import 'state/voicedrop_controller.dart';
import 'theme/voicedrop_theme.dart';
import 'ui/home_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      systemNavigationBarColor: Colors.transparent,
    ),
  );

  final controller = VoiceDropController(
    repository: LocalTaskRepository(),
    voiceService: DeviceVoiceCaptureService(),
    notificationService: LocalNotificationService(),
    widgetSyncService: HomeWidgetSyncService(),
  )..init();

  runApp(VoiceDropApp(controller: controller));
}

class VoiceDropApp extends StatelessWidget {
  const VoiceDropApp({super.key, required this.controller});

  final VoiceDropController controller;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'VoiceDrop',
      debugShowCheckedModeBanner: false,
      themeMode: ThemeMode.system,
      theme: VoiceDropTheme.build(Brightness.light),
      darkTheme: VoiceDropTheme.build(Brightness.dark),
      home: HomeScreen(controller: controller),
    );
  }
}
