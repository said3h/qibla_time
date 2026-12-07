import SwiftUI
import WidgetKit

struct ScheduledWidgetPrayer: Decodable, Equatable {
    let name: String
    let timeLabel: String
    let timestampMs: Int64

    var time: Date { Date(timeIntervalSince1970: Double(timestampMs) / 1_000) }
}

struct PrayerWidgetEntry: TimelineEntry {
    let date: Date
    let prayer: ScheduledWidgetPrayer?
}

struct PrayerWidgetProvider: TimelineProvider {
    private let appGroup = "group.com.qiblatime.shared"
    private let timelineKey = "ios_prayer_timeline_v1"

    func placeholder(in context: Context) -> PrayerWidgetEntry {
        let now = Date()
        return PrayerWidgetEntry(
            date: now,
            prayer: ScheduledWidgetPrayer(
                name: "Asr",
                timeLabel: "16:42",
                timestampMs: Int64(now.addingTimeInterval(3600).timeIntervalSince1970 * 1_000)
            )
        )
    }

    func getSnapshot(in context: Context, completion: @escaping (PrayerWidgetEntry) -> Void) {
        let now = Date()
        completion(context.isPreview ? placeholder(in: context) : makeTimeline(now: now).entries[0])
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<PrayerWidgetEntry>) -> Void) {
        completion(makeTimeline(now: Date()))
    }

    static func entries(
        from prayers: [ScheduledWidgetPrayer], now: Date
    ) -> [PrayerWidgetEntry] {
        let upcoming = prayers.filter { $0.time > now }.sorted { $0.time < $1.time }
        var entries = [PrayerWidgetEntry(date: now, prayer: upcoming.first)]
        for (index, prayer) in upcoming.enumerated() {
            let nextIndex = index + 1
            let next = nextIndex < upcoming.count ? upcoming[nextIndex] : nil
            entries.append(PrayerWidgetEntry(date: prayer.time, prayer: next))
        }
        // The last entry deliberately has no prayer: never show an expired time
        // indefinitely if the app hasn't had a chance to publish a new schedule.
        return entries
    }

    private func makeTimeline(now: Date) -> Timeline<PrayerWidgetEntry> {
        let json = UserDefaults(suiteName: appGroup)?.string(forKey: timelineKey)
        let prayers = json
            .flatMap { $0.data(using: .utf8) }
            .flatMap { try? JSONDecoder().decode([ScheduledWidgetPrayer].self, from: $0) } ?? []
        // A new schedule is pushed by the app. No periodic network/background task.
        return Timeline(entries: Self.entries(from: prayers, now: now), policy: .never)
    }
}

private struct PrayerWidgetView: View {
    @Environment(\.widgetFamily) private var family
    let entry: PrayerWidgetEntry

    private let gold = Color(red: 0.88, green: 0.72, blue: 0.34)
    private let midnight = Color(red: 0.06, green: 0.08, blue: 0.13)

    var body: some View {
        if #available(iOSApplicationExtension 17.0, *) {
            content.containerBackground(for: .widget) {
                if family == .systemSmall || family == .systemMedium { midnight }
            }
        } else if family == .systemSmall || family == .systemMedium {
            content.padding().background(midnight)
        } else {
            content
        }
    }

    @ViewBuilder
    private var content: some View {
        switch family {
        case .accessoryInline:
            if let prayer = entry.prayer {
                Text(verbatim: "\(prayer.name) · \(prayer.timeLabel)")
            } else {
                Text("Open Qibla Time")
            }
        case .accessoryRectangular:
            VStack(alignment: .leading, spacing: 2) {
                Text("Next prayer").font(.caption)
                if let prayer = entry.prayer {
                    Text(verbatim: "\(prayer.name) · \(prayer.timeLabel)")
                        .font(.headline)
                        .widgetAccentable()
                } else {
                    Text("Open Qibla Time").font(.caption)
                }
            }
            .lineLimit(1)
            .minimumScaleFactor(0.7)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        default:
            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    Text(verbatim: "Qibla Time").font(.caption.weight(.semibold))
                    Spacer(minLength: 4)
                    Image(systemName: "moon.stars").foregroundStyle(gold)
                }
                Spacer(minLength: 2)
                Text("Next prayer").font(.caption).foregroundStyle(.white.opacity(0.8))
                if let prayer = entry.prayer {
                    Text(verbatim: prayer.name)
                        .font(.title2.bold())
                        .foregroundStyle(gold)
                        .widgetAccentable()
                    Text(verbatim: prayer.timeLabel)
                        .font(.title3.monospacedDigit().weight(.semibold))
                } else {
                    Text("Open Qibla Time")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(gold)
                }
            }
            .lineLimit(1)
            .minimumScaleFactor(0.65)
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        }
    }
}

struct QiblaTimeWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "QiblaTimeWidget", provider: PrayerWidgetProvider()) { entry in
            PrayerWidgetView(entry: entry)
        }
        .configurationDisplayName("Next prayer")
        .description("See the name and time of your next prayer.")
        .supportedFamilies([.systemSmall, .systemMedium, .accessoryRectangular, .accessoryInline])
    }
}
