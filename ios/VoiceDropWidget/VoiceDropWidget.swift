import SwiftUI
import WidgetKit

private let appGroupId = "group.com.chrysaorlabs.voicedrop"
private let captureURL = URL(string: "voicedrop://capture?homeWidget")!

private enum WidgetPalette {
  static let background = Color(red: 18 / 255, green: 18 / 255, blue: 23 / 255)
  static let pillBackground = Color(red: 31 / 255, green: 31 / 255, blue: 38 / 255)
  static let pillBorder = Color.white.opacity(0.15)
  static let coral = Color(red: 1.0, green: 94 / 255, blue: 66 / 255)
  static let textPrimary = Color(red: 245 / 255, green: 245 / 255, blue: 247 / 255)
  static let textSecondary = Color(red: 156 / 255, green: 156 / 255, blue: 168 / 255)
}

struct VoiceDropTaskItem: Identifiable {
  let id: Int
  let title: String
  let meta: String
}

struct VoiceDropEntry: TimelineEntry {
  let date: Date
  let pendingCount: Int
  let tasks: [VoiceDropTaskItem]

  static var placeholder: VoiceDropEntry {
    VoiceDropEntry(
      date: Date(),
      pendingCount: 2,
      tasks: [
        VoiceDropTaskItem(id: 1, title: "Call Sarah about design review", meta: "Today 3:00 PM"),
        VoiceDropTaskItem(id: 2, title: "Send updated invoice", meta: "Tomorrow"),
      ]
    )
  }
}

struct VoiceDropProvider: TimelineProvider {
  func placeholder(in context: Context) -> VoiceDropEntry {
    .placeholder
  }

  func getSnapshot(in context: Context, completion: @escaping (VoiceDropEntry) -> Void) {
    if context.isPreview {
      completion(.placeholder)
      return
    }
    completion(loadEntry())
  }

  func getTimeline(in context: Context, completion: @escaping (Timeline<VoiceDropEntry>) -> Void) {
    let entry = loadEntry()
    let nextRefresh = Calendar.current.date(byAdding: .minute, value: 30, to: Date()) ?? Date().addingTimeInterval(1800)
    completion(Timeline(entries: [entry], policy: .after(nextRefresh)))
  }

  private func loadEntry() -> VoiceDropEntry {
    let defaults = UserDefaults(suiteName: appGroupId)
    let pendingCount = defaults?.integer(forKey: "pending_count") ?? 0

    let tasks: [VoiceDropTaskItem] = (1...3).compactMap { index in
      guard let rawTitle = defaults?.string(forKey: "task_\(index)") else {
        return nil
      }
      let title = rawTitle.trimmingCharacters(in: .whitespacesAndNewlines)
      guard !title.isEmpty else {
        return nil
      }
      let rawMeta = defaults?.string(forKey: "task_\(index)_meta") ?? ""
      let meta = rawMeta.trimmingCharacters(in: .whitespacesAndNewlines)
      return VoiceDropTaskItem(id: index, title: title, meta: meta)
    }

    return VoiceDropEntry(
      date: Date(),
      pendingCount: pendingCount,
      tasks: tasks
    )
  }
}

struct VoiceDropWidgetEntryView: View {
  @Environment(\.widgetFamily) private var family
  let entry: VoiceDropEntry

  private var statusLabel: String {
    entry.pendingCount == 0 ? "All clear" : "\(entry.pendingCount) pending"
  }

  var body: some View {
    Group {
      switch family {
      case .systemSmall:
        smallLayout
      default:
        mediumLayout
      }
    }
    .widgetURL(captureURL)
    .modifier(WidgetContainerBackground(color: WidgetPalette.background))
  }

  private var smallLayout: some View {
    VStack(alignment: .leading, spacing: 8) {
      HStack(spacing: 6) {
        Text("VoiceDrop")
          .font(.system(size: 13, weight: .bold))
          .foregroundColor(WidgetPalette.textPrimary)
          .lineLimit(1)

        Spacer(minLength: 4)

        Text(entry.pendingCount > 0 ? "\(entry.pendingCount)" : "0")
          .font(.system(size: 11, weight: .semibold))
          .foregroundColor(entry.pendingCount > 0 ? WidgetPalette.coral : WidgetPalette.textSecondary)
      }

      if entry.tasks.isEmpty {
        Text("Tap Dump for a 10-second voice note.")
          .font(.system(size: 12))
          .foregroundColor(WidgetPalette.textSecondary)
          .lineLimit(3)
          .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
      } else {
        VStack(alignment: .leading, spacing: 6) {
          ForEach(entry.tasks.prefix(2)) { task in
            taskRow(task, showMeta: false)
          }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
      }

      dumpPill(compact: false)
    }
  }

  private var mediumLayout: some View {
    VStack(alignment: .leading, spacing: 10) {
      HStack(alignment: .center, spacing: 8) {
        Text("VoiceDrop")
          .font(.system(size: 14, weight: .bold))
          .foregroundColor(WidgetPalette.textPrimary)

        Text(statusLabel)
          .font(.system(size: 12))
          .foregroundColor(WidgetPalette.textSecondary)
          .lineLimit(1)

        Spacer(minLength: 8)

        dumpPill(compact: true)
      }

      if entry.tasks.isEmpty {
        Text("Tap Dump for a 10-second voice note.")
          .font(.system(size: 13))
          .foregroundColor(WidgetPalette.textSecondary)
          .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
      } else {
        VStack(alignment: .leading, spacing: 7) {
          ForEach(entry.tasks.prefix(3)) { task in
            taskRow(task, showMeta: true)
          }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
      }
    }
  }

  private func taskRow(_ task: VoiceDropTaskItem, showMeta: Bool) -> some View {
    HStack(alignment: .center, spacing: 8) {
      Circle()
        .fill(WidgetPalette.coral)
        .frame(width: 7, height: 7)

      Text(task.title)
        .font(.system(size: 13, weight: .medium))
        .foregroundColor(WidgetPalette.textPrimary)
        .lineLimit(1)

      if showMeta && !task.meta.isEmpty {
        Spacer(minLength: 6)
        Text(task.meta)
          .font(.system(size: 11))
          .foregroundColor(WidgetPalette.textSecondary)
          .lineLimit(1)
      }
    }
  }

  private func dumpPill(compact: Bool) -> some View {
    HStack(spacing: 5) {
      Circle()
        .fill(WidgetPalette.coral)
        .frame(width: 6, height: 6)

      Text("Dump")
        .font(.system(size: 12, weight: .semibold))
        .foregroundColor(WidgetPalette.textPrimary)
    }
    .padding(.horizontal, 12)
    .padding(.vertical, 6)
    .frame(maxWidth: compact ? nil : .infinity)
    .background(
      Capsule()
        .fill(WidgetPalette.pillBackground)
        .overlay(
          Capsule()
            .stroke(WidgetPalette.pillBorder, lineWidth: 1)
        )
    )
  }
}

private struct WidgetContainerBackground: ViewModifier {
  let color: Color

  func body(content: Content) -> some View {
    if #available(iOSApplicationExtension 17.0, *) {
      content.containerBackground(for: .widget) {
        color
      }
    } else {
      content
        .padding(14)
        .background(color)
    }
  }
}

@main
struct VoiceDropWidget: Widget {
  let kind: String = "VoiceDropWidget"

  var body: some WidgetConfiguration {
    StaticConfiguration(kind: kind, provider: VoiceDropProvider()) { entry in
      VoiceDropWidgetEntryView(entry: entry)
    }
    .configurationDisplayName("VoiceDrop")
    .description("See your upcoming tasks and launch a quick 10-second voice dump.")
    .supportedFamilies([.systemSmall, .systemMedium])
  }
}
