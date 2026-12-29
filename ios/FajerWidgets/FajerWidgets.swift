import AppIntents
import SwiftUI
import WidgetKit

// MARK: data

/// What the app last sent: the coming prayer times and alarms.
struct WidgetPayload: Decodable {
  struct Prayer: Decodable, Hashable { let name: String; let at: Double; let time: String }
  struct Alarm: Decodable, Hashable { let title: String; let time: String; let days: String; let at: Double }
  struct Hijri: Decodable, Hashable { let date: String; let text: String; let short: String }

  let language: String
  let city: String?
  let nextPrayer: String
  let noAlarms: String
  let alarmsTitle: String
  let prayers: [Prayer]
  let alarms: [Alarm]
  /// Missing in data saved by older versions.
  var hijri: [Hijri]? = nil

  static func load() -> WidgetPayload? {
    guard let data = SharedStore.defaults.data(forKey: "widget") else { return nil }
    return try? JSONDecoder().decode(WidgetPayload.self, from: data)
  }

  static let sample = WidgetPayload(
    language: "ar", city: "الموصل", nextPrayer: "الصلاة القادمة", noAlarms: "لا توجد منبّهات",
    alarmsTitle: "المنبّهات",
    prayers: ["الفجر", "الظهر", "العصر", "المغرب", "العشاء"].enumerated().map {
      Prayer(name: $1, at: Date().timeIntervalSince1970 * 1000 + Double($0 + 1) * 3_600_000, time: "\($0 + 4):30 ص")
    },
    alarms: [Alarm(title: "صلاة الفجر", time: "5:28 ص", days: "كل يوم", at: Date().timeIntervalSince1970 * 1000 + 3_000_000)])
}

// MARK: configuration

enum WidgetContent: String, AppEnum {
  case both, prayer, alarms

  static var typeDisplayRepresentation: TypeDisplayRepresentation = "Content"
  static var caseDisplayRepresentations: [WidgetContent: DisplayRepresentation] = [
    .both: "Prayer and alarms",
    .prayer: "Next prayer",
    .alarms: "Alarms",
  ]
}

struct ContentIntent: WidgetConfigurationIntent {
  static var title: LocalizedStringResource = "Fajer Alarm"
  static var description = IntentDescription("Choose what the widget shows.")

  @Parameter(title: "Show", default: .both)
  var content: WidgetContent
}

// MARK: timeline

struct FajerEntry: TimelineEntry {
  let date: Date
  let content: WidgetContent
  let payload: WidgetPayload?

  var nextPrayer: WidgetPayload.Prayer? {
    payload?.prayers.first { $0.at / 1000 > date.timeIntervalSince1970 }
  }

  /// The five prayers of the day the next prayer belongs to.
  var day: [WidgetPayload.Prayer] {
    guard let payload, let next = nextPrayer, let index = payload.prayers.firstIndex(of: next) else { return [] }
    let start = index - index % 5
    return Array(payload.prayers[start..<min(start + 5, payload.prayers.count)])
  }

  /// The Hijri date of the entry's day.
  var hijri: WidgetPayload.Hijri? {
    let formatter = DateFormatter()
    formatter.locale = Locale(identifier: "en_US_POSIX")
    formatter.dateFormat = "yyyy-MM-dd"
    let today = formatter.string(from: date)
    return payload?.hijri?.first { $0.date == today }
  }

  var alarms: [WidgetPayload.Alarm] {
    payload?.alarms.filter { $0.at / 1000 > date.timeIntervalSince1970 } ?? []
  }
}

struct Provider: AppIntentTimelineProvider {
  func placeholder(in context: Context) -> FajerEntry {
    FajerEntry(date: .now, content: .both, payload: .sample)
  }

  func snapshot(for configuration: ContentIntent, in context: Context) async -> FajerEntry {
    FajerEntry(date: .now, content: configuration.content, payload: WidgetPayload.load() ?? .sample)
  }

  /// One entry now and one at every coming prayer and alarm, so the widget
  /// moves on by itself while the app is closed.
  func timeline(for configuration: ContentIntent, in context: Context) async -> Timeline<FajerEntry> {
    let payload = WidgetPayload.load()
    let now = Date()
    // Midnights too, so the Hijri date turns over.
    let midnights = (1...3).compactMap { Calendar.current.date(byAdding: .day, value: $0, to: Calendar.current.startOfDay(for: now)) }
    let moments = (((payload?.prayers.map(\.at) ?? []) + (payload?.alarms.map(\.at) ?? []))
      .map { Date(timeIntervalSince1970: $0 / 1000 + 1) } + midnights)
      .filter { $0 > now }
      .sorted()
      .prefix(30)
    let entries = [now] + moments
    return Timeline(
      entries: entries.map { FajerEntry(date: $0, content: configuration.content, payload: payload) },
      policy: .atEnd)
  }
}

// MARK: views

private let gold = Color(red: 0.91, green: 0.76, blue: 0.45)

struct FajerWidgetView: View {
  @Environment(\.widgetFamily) private var family
  let entry: FajerEntry

  var body: some View {
    let rtl = entry.payload?.language != "en"
    let content = entry.content
    VStack(alignment: .leading, spacing: 4) {
    // hijri date, on the wider sizes
    if family != .systemSmall, let hijri = entry.hijri {
      Text(hijri.text).font(.caption2.weight(.semibold)).foregroundStyle(gold.opacity(0.9)).lineLimit(1)
    }
    Group {
      switch (family, content) {
      // 2x2
      case (.systemSmall, .alarms):
        AlarmList(entry: entry, limit: 2)
      case (.systemSmall, _):
        VStack(alignment: .leading, spacing: 2) {
          PrayerHeader(entry: entry, size: 30)
          Spacer(minLength: 0)
          if content == .both, let alarm = entry.alarms.first {
            Label(alarm.time, systemImage: "alarm.fill").font(.caption.weight(.semibold)).foregroundStyle(gold)
          }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)

      // 2x4
      case (.systemMedium, .alarms):
        AlarmList(entry: entry, limit: 3)
      case (.systemMedium, .prayer):
        VStack(alignment: .leading, spacing: 8) {
          PrayerHeader(entry: entry, size: 32)
          TimesRow(entry: entry)
        }
      case (.systemMedium, .both):
        HStack(alignment: .top, spacing: 14) {
          PrayerHeader(entry: entry, size: 30).frame(maxWidth: .infinity, alignment: .leading)
          AlarmList(entry: entry, limit: 2)
        }

      // 4x4
      default:
        VStack(alignment: .leading, spacing: 12) {
          if content != .alarms {
            PrayerHeader(entry: entry, size: 44)
            TimesRow(entry: entry)
          }
          if content != .prayer {
            AlarmList(entry: entry, limit: content == .both ? 3 : 5)
          }
          Spacer(minLength: 0)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
      }
    }
    }
    .environment(\.layoutDirection, rtl ? .rightToLeft : .leftToRight)
    .containerBackground(for: .widget) {
      // night sky over the Mosul skyline
      ZStack(alignment: .bottom) {
        LinearGradient(
          colors: [Color(red: 0.03, green: 0.05, blue: 0.15), Color(red: 0.08, green: 0.13, blue: 0.30),
                   Color(red: 0.23, green: 0.18, blue: 0.34)],
          startPoint: .top, endPoint: .bottom)
        Skyline().fill(Color(red: 0.03, green: 0.05, blue: 0.13).opacity(0.85)).frame(height: 44)
      }
    }
  }
}

/// The next prayer with a live countdown.
struct PrayerHeader: View {
  @Environment(\.widgetFamily) private var family
  let entry: FajerEntry
  let size: CGFloat

  var body: some View {
    VStack(alignment: .leading, spacing: 1) {
      Text(
        family == .systemSmall && entry.hijri != nil
          ? entry.hijri!.short
          : [entry.payload?.nextPrayer, entry.payload?.city].compactMap { $0 }.joined(separator: " · "))
        .font(.caption2).foregroundStyle(.white.opacity(0.7)).lineLimit(1)
      if let next = entry.nextPrayer {
        Text(next.name).font(.headline).foregroundStyle(gold)
        Text(Date(timeIntervalSince1970: next.at / 1000), style: .timer)
          .font(.system(size: size, weight: .light, design: .rounded))
          .monospacedDigit()
          .foregroundStyle(.white)
          .environment(\.layoutDirection, .leftToRight)
          .contentTransition(.numericText(countsDown: true))
        Text(next.time).font(.caption).foregroundStyle(.white.opacity(0.7))
      }
    }
  }
}

/// The five prayer times of the day, the next one highlighted.
struct TimesRow: View {
  let entry: FajerEntry

  var body: some View {
    HStack(spacing: 4) {
      ForEach(entry.day, id: \.self) { prayer in
        VStack(spacing: 1) {
          Text(prayer.name).font(.system(size: 10)).foregroundStyle(.white.opacity(0.8)).lineLimit(1)
          Text(prayer.time.components(separatedBy: " ").first ?? prayer.time)
            .font(.system(size: 12, weight: .bold)).foregroundStyle(.white).lineLimit(1)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 5)
        .background(
          RoundedRectangle(cornerRadius: 10).fill(prayer == entry.nextPrayer ? gold.opacity(0.28) : .white.opacity(0.1)))
      }
    }
  }
}

/// The coming alarms, each with its time, name and repeat days.
struct AlarmList: View {
  let entry: FajerEntry
  let limit: Int

  var body: some View {
    VStack(alignment: .leading, spacing: 6) {
      Text(entry.alarms.isEmpty ? entry.payload?.noAlarms ?? "" : entry.payload?.alarmsTitle ?? "")
        .font(.caption.weight(.bold)).foregroundStyle(gold)
      ForEach(entry.alarms.prefix(limit), id: \.self) { alarm in
        VStack(alignment: .leading, spacing: 0) {
          Text(alarm.time).font(.system(size: 22, weight: .light, design: .rounded)).foregroundStyle(.white)
          Text("\(alarm.title) · \(alarm.days)").font(.caption2).foregroundStyle(.white.opacity(0.7)).lineLimit(1)
        }
      }
    }
    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
  }
}

/// A dome and the leaning Al-Hadba minaret.
struct Skyline: Shape {
  func path(in rect: CGRect) -> Path {
    var path = Path()
    let w = rect.width, h = rect.height
    path.addRect(CGRect(x: 0, y: h - 6, width: w, height: 6))
    path.addRect(CGRect(x: w * 0.12, y: h - 16, width: w * 0.2, height: 16))
    path.move(to: CGPoint(x: w * 0.14, y: h - 16))
    path.addQuadCurve(to: CGPoint(x: w * 0.22, y: h - 38), control: CGPoint(x: w * 0.12, y: h - 30))
    path.addQuadCurve(to: CGPoint(x: w * 0.30, y: h - 16), control: CGPoint(x: w * 0.32, y: h - 30))
    path.move(to: CGPoint(x: w * 0.76, y: h))
    path.addQuadCurve(to: CGPoint(x: w * 0.80, y: h - 34), control: CGPoint(x: w * 0.765, y: h - 20))
    path.addLine(to: CGPoint(x: w * 0.83, y: h - 33))
    path.addLine(to: CGPoint(x: w * 0.815, y: h))
    path.addRect(CGRect(x: w * 0.79, y: h - 38, width: w * 0.05, height: 4))
    path.addEllipse(in: CGRect(x: w * 0.807, y: h - 44, width: 6, height: 6))
    return path
  }
}

// MARK: widget

struct FajerWidget: Widget {
  var body: some WidgetConfiguration {
    AppIntentConfiguration(kind: "FajerWidget", intent: ContentIntent.self, provider: Provider()) { entry in
      FajerWidgetView(entry: entry)
    }
    .configurationDisplayName("Fajer Alarm")
    .description("The next prayer, your alarms, or both.")
    .supportedFamilies([.systemSmall, .systemMedium, .systemLarge])
  }
}

@main
struct FajerWidgets: WidgetBundle {
  var body: some Widget { FajerWidget() }
}
