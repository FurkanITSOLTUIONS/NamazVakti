import Foundation
import SwiftUI
import WidgetKit

private let appGroupId = "group.com.furkan.namazVakti"

struct PrayerTime: Codable, Identifiable {
  var id: String { "\(name)-\(epoch)" }
  let name: String
  let time: String
  let epoch: Int
}

struct PrayerEntry: TimelineEntry {
  let date: Date
  let location: String
  let hijri: String
  let times: [PrayerTime]
}

private func loadData() -> (String, String, [PrayerTime]) {
  let defaults = UserDefaults(suiteName: appGroupId)
  let location = defaults?.string(forKey: "loc") ?? ""
  let hijri = defaults?.string(forKey: "hijri") ?? ""
  var times: [PrayerTime] = []
  if let raw = defaults?.string(forKey: "times"),
     let data = raw.data(using: .utf8) {
    times = (try? JSONDecoder().decode([PrayerTime].self, from: data)) ?? []
  }
  return (location, hijri, times)
}

private func nextPrayer(_ times: [PrayerTime], after date: Date) -> PrayerTime? {
  let now = Int(date.timeIntervalSince1970)
  return times.first(where: { $0.epoch > now })
}

private func countdown(to epoch: Int, from date: Date) -> String {
  let diff = max(0, epoch - Int(date.timeIntervalSince1970))
  let h = diff / 3600
  let m = (diff % 3600) / 60
  let s = diff % 60
  return String(format: "%02d:%02d:%02d", h, m, s)
}

private let sampleTimes = [
  PrayerTime(name: "İmsak", time: "05:12", epoch: 0),
  PrayerTime(name: "Öğle", time: "13:05", epoch: 0),
  PrayerTime(name: "İkindi", time: "16:20", epoch: 0),
  PrayerTime(name: "Akşam", time: "19:03", epoch: 0),
  PrayerTime(name: "Yatsı", time: "20:30", epoch: 0),
]

struct Provider: TimelineProvider {
  func placeholder(in context: Context) -> PrayerEntry {
    PrayerEntry(date: Date(), location: "İstanbul", hijri: "", times: sampleTimes)
  }

  func getSnapshot(in context: Context, completion: @escaping (PrayerEntry) -> Void) {
    let (location, hijri, times) = loadData()
    completion(PrayerEntry(
      date: Date(),
      location: location.isEmpty ? "Namaz Vakitleri" : location,
      hijri: hijri,
      times: times.isEmpty ? sampleTimes : times
    ))
  }

  func getTimeline(in context: Context, completion: @escaping (Timeline<PrayerEntry>) -> Void) {
    let (location, hijri, times) = loadData()
    let now = Date()
    var entries: [PrayerEntry] = []
    for i in 0..<30 {
      entries.append(PrayerEntry(
        date: now.addingTimeInterval(Double(i) * 60),
        location: location,
        hijri: hijri,
        times: times
      ))
    }
    completion(Timeline(entries: entries, policy: .atEnd))
  }
}

extension View {
  @ViewBuilder
  func widgetBackground(_ background: some View) -> some View {
    if #available(iOSApplicationExtension 17.0, *) {
      containerBackground(for: .widget) { background }
    } else {
      ZStack { background; self }
    }
  }
}

struct NamazVaktiWidgetEntryView: View {
  @Environment(\.widgetFamily) private var family
  var entry: PrayerEntry

  private var next: PrayerTime? { nextPrayer(entry.times, after: entry.date) }

  private var background: some View {
    LinearGradient(
      colors: [Color(red: 0.0, green: 0.588, blue: 0.533),
               Color(red: 0.0, green: 0.302, blue: 0.251)],
      startPoint: .top,
      endPoint: .bottom
    )
  }

  private var gold: Color { Color(red: 1.0, green: 0.843, blue: 0.0) }

  var body: some View {
    Group {
      if family == .systemSmall {
        small
      } else if family == .systemLarge {
        large
      } else {
        medium
      }
    }
    .padding(14)
    .widgetBackground(background)
    .widgetURL(URL(string: "namazvakti://open"))
  }

  private var header: some View {
    VStack(alignment: .leading, spacing: 2) {
      Text(entry.location.isEmpty ? "Namaz Vakitleri" : entry.location)
        .font(.caption2)
        .foregroundColor(.white.opacity(0.85))
        .lineLimit(1)
      if !entry.hijri.isEmpty {
        Text(entry.hijri)
          .font(.system(size: 9))
          .foregroundColor(gold.opacity(0.9))
          .lineLimit(1)
      }
    }
  }

  private var small: some View {
    VStack(alignment: .leading, spacing: 6) {
      header
      Spacer(minLength: 0)
      if let next {
        Text(next.name)
          .font(.system(size: 15, weight: .bold))
          .foregroundColor(gold)
        Text(next.time)
          .font(.system(size: 26, weight: .bold))
          .foregroundColor(.white)
        Text(countdown(to: next.epoch, from: entry.date))
          .font(.system(size: 13, weight: .semibold, design: .monospaced))
          .foregroundColor(.white.opacity(0.9))
      } else {
        Text("—")
          .font(.title)
          .foregroundColor(.white)
      }
    }
    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
  }

  private var medium: some View {
    HStack(spacing: 12) {
      VStack(alignment: .leading, spacing: 4) {
        header
        Spacer(minLength: 0)
        if let next {
          Text(next.name)
            .font(.system(size: 16, weight: .bold))
            .foregroundColor(gold)
          Text(next.time)
            .font(.system(size: 30, weight: .bold))
            .foregroundColor(.white)
          Text(countdown(to: next.epoch, from: entry.date))
            .font(.system(size: 13, weight: .semibold, design: .monospaced))
            .foregroundColor(.white.opacity(0.9))
        }
      }
      .frame(maxWidth: .infinity, alignment: .leading)

      VStack(alignment: .leading, spacing: 4) {
        ForEach(Array(entry.times.filter { $0.epoch > 0 }.prefix(6))) { item in
          HStack {
            Text(item.name)
              .font(.system(size: 11))
              .foregroundColor(item.id == next?.id ? gold : .white.opacity(0.8))
            Spacer(minLength: 4)
            Text(item.time)
              .font(.system(size: 11, weight: .semibold))
              .foregroundColor(item.id == next?.id ? gold : .white)
          }
        }
      }
      .frame(maxWidth: .infinity, alignment: .leading)
    }
  }
  private var large: some View {
    VStack(alignment: .leading, spacing: 8) {
      header
      if let next {
        HStack(alignment: .firstTextBaseline, spacing: 8) {
          Text(next.name)
            .font(.system(size: 20, weight: .bold))
            .foregroundColor(gold)
          Spacer(minLength: 4)
          Text(next.time)
            .font(.system(size: 28, weight: .bold))
            .foregroundColor(.white)
        }
        Text(countdown(to: next.epoch, from: entry.date))
          .font(.system(size: 14, weight: .semibold, design: .monospaced))
          .foregroundColor(.white.opacity(0.9))
      }
      VStack(alignment: .leading, spacing: 5) {
        ForEach(Array(entry.times.filter { $0.epoch > 0 })) { item in
          HStack {
            Text(item.name)
              .font(.system(size: 13))
              .foregroundColor(item.id == next?.id ? gold : .white.opacity(0.85))
            Spacer(minLength: 4)
            Text(item.time)
              .font(.system(size: 13, weight: .semibold))
              .foregroundColor(item.id == next?.id ? gold : .white)
          }
        }
      }
    }
    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
  }
}

@main
struct NamazVaktiWidget: Widget {
  let kind: String = "NamazVaktiWidget"

  var body: some WidgetConfiguration {
    StaticConfiguration(kind: kind, provider: Provider()) { entry in
      NamazVaktiWidgetEntryView(entry: entry)
    }
    .configurationDisplayName("Namaz Vakitleri")
    .description("Sonraki namaz vakti ve günün vakitleri.")
    .supportedFamilies([.systemSmall, .systemMedium, .systemLarge])
  }
}
