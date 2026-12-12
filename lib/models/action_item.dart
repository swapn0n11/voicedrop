import 'dart:convert';

enum TaskPriority {
  high,
  normal,
  low;

  String get label => switch (this) {
        TaskPriority.high => 'Urgent',
        TaskPriority.normal => 'Normal',
        TaskPriority.low => 'Later',
      };
}

enum AiProvider {
  gemini,
  openai;

  String get displayName => switch (this) {
        AiProvider.gemini => 'Gemini',
        AiProvider.openai => 'OpenAI',
      };
}

enum TaskFilter {
  all,
  today,
  urgent,
  done;

  String get label => switch (this) {
        TaskFilter.all => 'Inbox',
        TaskFilter.today => 'Today',
        TaskFilter.urgent => 'Urgent',
        TaskFilter.done => 'Done',
      };
}

class ActionItem {
  const ActionItem({
    required this.id,
    required this.title,
    required this.createdAt,
    this.rawTranscript = '',
    this.dueLabel,
    this.scheduledAt,
    this.tag,
    this.priority = TaskPriority.normal,
    this.isDone = false,
    this.completedAt,
    this.parsedByAi = false,
  });

  final String id;
  final String title;
  final String rawTranscript;
  final String? dueLabel;
  final DateTime? scheduledAt;
  final String? tag;
  final TaskPriority priority;
  final bool isDone;
  final DateTime createdAt;
  final DateTime? completedAt;
  final bool parsedByAi;

  ActionItem copyWith({
    String? id,
    String? title,
    String? rawTranscript,
    String? dueLabel,
    bool clearDueLabel = false,
    DateTime? scheduledAt,
    bool clearScheduledAt = false,
    String? tag,
    bool clearTag = false,
    TaskPriority? priority,
    bool? isDone,
    DateTime? createdAt,
    DateTime? completedAt,
    bool clearCompletedAt = false,
    bool? parsedByAi,
  }) {
    return ActionItem(
      id: id ?? this.id,
      title: title ?? this.title,
      rawTranscript: rawTranscript ?? this.rawTranscript,
      dueLabel: clearDueLabel ? null : (dueLabel ?? this.dueLabel),
      scheduledAt:
          clearScheduledAt ? null : (scheduledAt ?? this.scheduledAt),
      tag: clearTag ? null : (tag ?? this.tag),
      priority: priority ?? this.priority,
      isDone: isDone ?? this.isDone,
      createdAt: createdAt ?? this.createdAt,
      completedAt: clearCompletedAt ? null : (completedAt ?? this.completedAt),
      parsedByAi: parsedByAi ?? this.parsedByAi,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'rawTranscript': rawTranscript,
        'dueLabel': dueLabel,
        'scheduledAt': scheduledAt?.toIso8601String(),
        'tag': tag,
        'priority': priority.name,
        'isDone': isDone,
        'createdAt': createdAt.toIso8601String(),
        'completedAt': completedAt?.toIso8601String(),
        'parsedByAi': parsedByAi,
      };

  factory ActionItem.fromJson(Map<String, dynamic> json) {
    final priorityName = json['priority'] as String? ?? 'normal';
    return ActionItem(
      id: json['id'] as String,
      title: json['title'] as String,
      rawTranscript: json['rawTranscript'] as String? ?? '',
      dueLabel: json['dueLabel'] as String?,
      scheduledAt: json['scheduledAt'] != null
          ? DateTime.tryParse(json['scheduledAt'] as String)
          : null,
      tag: json['tag'] as String?,
      priority: TaskPriority.values.firstWhere(
        (p) => p.name == priorityName,
        orElse: () => TaskPriority.normal,
      ),
      isDone: json['isDone'] as bool? ?? false,
      createdAt: DateTime.tryParse(json['createdAt'] as String? ?? '') ??
          DateTime.now(),
      completedAt: json['completedAt'] != null
          ? DateTime.tryParse(json['completedAt'] as String)
          : null,
      parsedByAi: json['parsedByAi'] as bool? ?? false,
    );
  }

  static String encodeList(List<ActionItem> items) =>
      jsonEncode(items.map((e) => e.toJson()).toList());

  static List<ActionItem> decodeList(String source) {
    final decoded = jsonDecode(source);
    if (decoded is! List) return const [];
    return decoded
        .whereType<Map<String, dynamic>>()
        .map(ActionItem.fromJson)
        .toList();
  }
}

class VoiceSettings {
  const VoiceSettings({
    this.aiEnabled = false,
    this.provider = AiProvider.gemini,
    this.hapticsEnabled = true,
    this.notificationsEnabled = true,
    this.hasApiKey = false,
  });

  final bool aiEnabled;
  final AiProvider provider;
  final bool hapticsEnabled;
  final bool notificationsEnabled;
  final bool hasApiKey;

  VoiceSettings copyWith({
    bool? aiEnabled,
    AiProvider? provider,
    bool? hapticsEnabled,
    bool? notificationsEnabled,
    bool? hasApiKey,
  }) {
    return VoiceSettings(
      aiEnabled: aiEnabled ?? this.aiEnabled,
      provider: provider ?? this.provider,
      hapticsEnabled: hapticsEnabled ?? this.hapticsEnabled,
      notificationsEnabled: notificationsEnabled ?? this.notificationsEnabled,
      hasApiKey: hasApiKey ?? this.hasApiKey,
    );
  }
}
