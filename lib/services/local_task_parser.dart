import '../models/action_item.dart';
import 'due_date_resolver.dart';

/// Deterministic offline parser that splits messy spoken dumps into clean
/// [ActionItem]s with inferred due times, priorities, and category tags.
class LocalTaskParser {
  const LocalTaskParser();

  static final RegExp _sentenceBoundary = RegExp(
    r'(?:[\n;•]+|\.\s+|\?\s+|!\s+|,\s+(?=(?:and|also|then|plus|oh|don\x27t|remember|call|buy|email|send|book|fix|check|pick|grab|finish|pay|cancel|clean|reply|text|schedule|review|write|update|make)\b))',
    caseSensitive: false,
  );

  static final RegExp _connectorBoundary = RegExp(
    r'\s+(?:and\s+then|and\s+also|oh\s+and|plus\s+also|and\s+(?=i\s+(?:need|have|gotta|should)|don\x27t\s+forget|remember\s+to|make\s+sure|also|call|email|text|send|buy|pick\s+up|grab|book|schedule|fix|check|pay|finish|clean|reply|write|update)|also\s+|then\s+(?=call|email|text|send|buy|pick|grab|book|schedule|fix|check|pay|finish|clean|reply|write|update)|(?:first|second|third|lastly),?\s+)',
    caseSensitive: false,
  );

  static final RegExp _leadingFiller = RegExp(
    r'^(?:uh+|um+|er+|ah+|okay\s+so|ok\s+so|so|hey|well|actually|basically|yeah|oh\s+and|oh|and\s+then|and\s+also|and|also|then|plus|please|can\s+you|could\s+you|i\s+need\s+to|i\s+have\s+to|i\s+got\s+to|i\s+gotta|gotta|need\s+to|have\s+to|remind\s+me\s+to|remember\s+to|don\x27t\s+forget\s+to|make\s+sure\s+to|make\s+sure\s+i|i\s+should|we\s+need\s+to|just)\b[\s,:-]*',
    caseSensitive: false,
  );

  static final RegExp _inlineFiller = RegExp(
    r'\b(?:uh+|um+|like(?=\s+(?:a|the|to|my|this|that|at)))\b',
    caseSensitive: false,
  );

  static final RegExp _urgentPattern = RegExp(
    r'\b(?:urgent|asap|right\s+now|immediately|critical|super\s+important|high\s+priority|top\s+priority)\b|!{2,}',
    caseSensitive: false,
  );

  static final RegExp _lowPriorityPattern = RegExp(
    r'\b(?:maybe|eventually|someday|whenever|low\s+priority|no\s+rush|if\s+i\s+have\s+time)\b',
    caseSensitive: false,
  );

  static final RegExp _explicitTagPattern = RegExp(r'(?:^|\s)#([a-zA-Z0-9_-]+)');

  static final RegExp _timeOfDayPattern = RegExp(
    r'\b(?:at|by|around|before)\s+(\d{1,2})(?::(\d{2}))?\s*(am|pm|a\.m\.|p\.m\.)?\b|\b(\d{1,2})(?::(\d{2}))?\s*(am|pm)\b',
    caseSensitive: false,
  );

  static final RegExp _relativeDayPattern = RegExp(
    r'\b(today|tonight|tomorrow|this\s+morning|this\s+afternoon|this\s+evening|next\s+week|this\s+weekend|monday|tuesday|wednesday|thursday|friday|saturday|sunday)\b',
    caseSensitive: false,
  );

  List<ActionItem> parse(String transcript, {DateTime? now}) {
    final cleanedInput = transcript.trim();
    if (cleanedInput.isEmpty) return const [];

    final timestamp = now ?? DateTime.now();
    final segments = _splitIntoSegments(cleanedInput);
    final items = <ActionItem>[];

    for (var i = 0; i < segments.length; i++) {
      final item = _parseSegment(
        segments[i],
        rawTranscript: cleanedInput,
        index: i,
        timestamp: timestamp,
      );
      if (item != null) {
        items.add(item);
      }
    }

    return items;
  }

  List<String> _splitIntoSegments(String text) {
    final firstPass = text
        .split(_sentenceBoundary)
        .map((s) => s.trim())
        .where((s) => s.isNotEmpty)
        .toList();

    final segments = <String>[];
    for (final chunk in firstPass) {
      final subChunks = chunk
          .split(_connectorBoundary)
          .map((s) => s.trim())
          .where((s) => s.isNotEmpty);
      segments.addAll(subChunks);
    }
    return segments;
  }

  ActionItem? _parseSegment(
    String segment, {
    required String rawTranscript,
    required int index,
    required DateTime timestamp,
  }) {
    var working = segment.trim();

    // Extract explicit #tag if spoken/typed.
    String? explicitTag;
    final tagMatch = _explicitTagPattern.firstMatch(working);
    if (tagMatch != null) {
      explicitTag = tagMatch.group(1)?.toLowerCase();
      working = working.replaceFirst(_explicitTagPattern, ' ').trim();
    }

    // Detect priority and strip explicit priority markers.
    var priority = TaskPriority.normal;
    if (_urgentPattern.hasMatch(working)) {
      priority = TaskPriority.high;
      working = working.replaceAll(_urgentPattern, ' ').trim();
    } else if (_lowPriorityPattern.hasMatch(working)) {
      priority = TaskPriority.low;
      working = working.replaceAll(_lowPriorityPattern, ' ').trim();
    }

    // Extract due day + time.
    final dueParts = <String>[];
    final dayMatch = _relativeDayPattern.firstMatch(working);
    if (dayMatch != null) {
      dueParts.add(_formatDayLabel(dayMatch.group(1)!));
      working = working.replaceFirst(_relativeDayPattern, ' ').trim();
    }

    final timeMatch = _timeOfDayPattern.firstMatch(working);
    if (timeMatch != null) {
      final formattedTime = _formatTimeMatch(timeMatch);
      if (formattedTime != null) {
        dueParts.add(formattedTime);
        working = working.replaceFirst(_timeOfDayPattern, ' ').trim();
      }
    }

    final dueLabel = dueParts.isEmpty ? null : dueParts.join(' · ');

    // Strip leading conversational fillers repeatedly (e.g. "oh, I need to").
    working = working.replaceAll(_inlineFiller, ' ');
    String previous;
    do {
      previous = working;
      working = working.replaceFirst(_leadingFiller, '').trim();
    } while (working != previous);

    // Strip trailing punctuation / stray prepositions left behind.
    working = working
        .replaceAll(RegExp(r'\s+'), ' ')
        .replaceAll(RegExp(r'[\s,.;:!?-]+$'), '')
        .replaceAll(RegExp(r'^[\s,.;:!?-]+'), '')
        .trim();

    if (working.length < 2) return null;

    final title = _capitalizeFirst(working);
    final inferredTag = explicitTag ?? _inferTag(title);
    final scheduledAt =
        const DueDateResolver().resolve(dueLabel, now: timestamp);

    return ActionItem(
      id: '${timestamp.microsecondsSinceEpoch}_$index',
      title: title,
      rawTranscript: rawTranscript,
      dueLabel: dueLabel,
      scheduledAt: scheduledAt,
      tag: inferredTag,
      priority: priority,
      createdAt: timestamp,
      parsedByAi: false,
    );
  }

  String _formatDayLabel(String raw) {
    final normalized = raw.toLowerCase().replaceAll(RegExp(r'\s+'), ' ').trim();
    return switch (normalized) {
      'today' => 'Today',
      'tonight' => 'Tonight',
      'tomorrow' => 'Tomorrow',
      'this morning' => 'This morning',
      'this afternoon' => 'This afternoon',
      'this evening' => 'This evening',
      'next week' => 'Next week',
      'this weekend' => 'Weekend',
      _ => _capitalizeFirst(normalized),
    };
  }

  String? _formatTimeMatch(RegExpMatch match) {
    final hourStr = match.group(1) ?? match.group(4);
    final minStr = match.group(2) ?? match.group(5);
    final meridiemRaw = (match.group(3) ?? match.group(6) ?? '')
        .replaceAll('.', '')
        .toUpperCase();

    final hour = int.tryParse(hourStr ?? '');
    if (hour == null || hour < 0 || hour > 23) return null;

    final mins = minStr != null ? ':$minStr' : '';
    if (meridiemRaw.isNotEmpty) {
      return '$hour$mins $meridiemRaw';
    }
    if (hour >= 13) {
      return '${hour - 12}$mins PM';
    }
    if (hour == 0) {
      return '12$mins AM';
    }
    return '$hour$mins';
  }

  String? _inferTag(String title) {
    final lower = title.toLowerCase();
    if (RegExp(r'\b(call|phone|text|reply|email|dm|message|ping)\b')
        .hasMatch(lower)) {
      return 'reach-out';
    }
    if (RegExp(r'\b(buy|order|pick up|grab|groceries|milk|coffee|shop)\b')
        .hasMatch(lower)) {
      return 'errand';
    }
    if (RegExp(r'\b(fix|deploy|review|pr|commit|ship|code|build|meeting|deck|doc)\b')
        .hasMatch(lower)) {
      return 'work';
    }
    if (RegExp(r'\b(gym|run|walk|doctor|dentist|meds|water|workout)\b')
        .hasMatch(lower)) {
      return 'health';
    }
    if (RegExp(r'\b(pay|bill|rent|bank|invoice|tax)\b').hasMatch(lower)) {
      return 'finance';
    }
    if (RegExp(r'\b(clean|wash|laundry|dishes|trash|water plants)\b')
        .hasMatch(lower)) {
      return 'home';
    }
    return null;
  }

  String _capitalizeFirst(String input) {
    if (input.isEmpty) return input;
    return input[0].toUpperCase() + input.substring(1);
  }
}
