import SwiftUI
import WidgetKit

struct ScheduledWidgetPrayer: Decodable, Equatable {
    let name: String
    let timeLabel: String
    let timestampMs: Int64

    var time: Date { Date(timeIntervalSince1970: Double(timestampMs) / 1_000) }
}

struct DailyDuaWidgetItem: Decodable, Equatable {
    let id: String
    let arabicText: String
    let translation: String
    let source: String
    let reference: String
}

struct DailyDuaWidgetSchedule: Decodable {
    let cycle: [DailyDuaWidgetItem]
    let specialDateIds: [String: String]
    let specialItems: [String: DailyDuaWidgetItem]

    func item(for date: Date) -> DailyDuaWidgetItem? {
        let key = Self.localDateKey(for: date)
        if let specialId = specialDateIds[key], let item = specialItems[specialId] {
            return item
        }
        guard !cycle.isEmpty else { return nil }
        let local = Calendar.current.dateComponents([.year, .month, .day], from: date)
        var utc = Calendar(identifier: .gregorian)
        utc.timeZone = TimeZone(secondsFromGMT: 0)!
        guard
            let civilDate = utc.date(from: local),
            let anchor = utc.date(from: DateComponents(year: 2024, month: 1, day: 1))
        else {
            return nil
        }
        let days = utc.dateComponents([.day], from: anchor, to: civilDate).day ?? 0
        let index = ((days % cycle.count) + cycle.count) % cycle.count
        return cycle[index]
    }

    private static func localDateKey(for date: Date) -> String {
        let parts = Calendar.current.dateComponents([.year, .month, .day], from: date)
        return String(
            format: "%04d-%02d-%02d",
            locale: Locale(identifier: "en_US_POSIX"),
            parts.year!, parts.month!, parts.day!
        )
    }
}

struct PrayerWidgetEntry: TimelineEntry {
    let date: Date
    let prayer: ScheduledWidgetPrayer?
    let dua: DailyDuaWidgetItem?
}

struct PrayerWidgetProvider: TimelineProvider {
    private let appGroup = "group.com.qiblatime.shared"
    private let timelineKey = "ios_prayer_timeline_v1"
    private let dailyDuaScheduleKey = "daily_dua_schedule_v2"
    private let widgetReadDiagnosticKey = "ios_widget_read_diagnostic_v1"

    func placeholder(in context: Context) -> PrayerWidgetEntry {
        let now = Date()
        return PrayerWidgetEntry(
            date: now,
            prayer: ScheduledWidgetPrayer(
                name: "Asr",
                timeLabel: "16:42",
                timestampMs: Int64(now.addingTimeInterval(3600).timeIntervalSince1970 * 1_000)
            ),
            dua: nil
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
        from prayers: [ScheduledWidgetPrayer],
        dailyDuaSchedule: DailyDuaWidgetSchedule,
        now: Date
    ) -> [PrayerWidgetEntry] {
        let upcoming = prayers.filter { $0.time > now }.sorted { $0.time < $1.time }
        var entries = [PrayerWidgetEntry(
            date: now,
            prayer: upcoming.first,
            dua: dailyDuaSchedule.item(for: now)
        )]
        for (index, prayer) in upcoming.enumerated() {
            let nextIndex = index + 1
            let next = nextIndex < upcoming.count ? upcoming[nextIndex] : nil
            entries.append(PrayerWidgetEntry(
                date: prayer.time,
                prayer: next,
                dua: dailyDuaSchedule.item(for: prayer.time)
            ))
        }
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: now)
        for offset in 1...7 {
            guard let midnight = calendar.date(byAdding: .day, value: offset, to: today) else {
                continue
            }
            let prayer = upcoming.first { $0.time >= midnight }
            entries.append(PrayerWidgetEntry(
                date: midnight,
                prayer: prayer,
                dua: dailyDuaSchedule.item(for: midnight)
            ))
        }
        // The last entry deliberately has no prayer: never show an expired time
        // indefinitely if the app hasn't had a chance to publish a new schedule.
        return entries.sorted { $0.date < $1.date }
    }

    private func makeTimeline(now: Date) -> Timeline<PrayerWidgetEntry> {
        let defaults = UserDefaults(suiteName: appGroup)
        let json = defaults?.string(forKey: timelineKey)
        let prayers = json
            .flatMap { $0.data(using: .utf8) }
            .flatMap { try? JSONDecoder().decode([ScheduledWidgetPrayer].self, from: $0) } ?? []
        let duaJson = defaults?.string(forKey: dailyDuaScheduleKey)
        let dailyDuaSchedule = duaJson
            .flatMap { $0.data(using: .utf8) }
            .flatMap { try? JSONDecoder().decode(DailyDuaWidgetSchedule.self, from: $0) }
            ?? DailyDuaWidgetSchedule(cycle: [], specialDateIds: [:], specialItems: [:])
        let entries = Self.entries(from: prayers, dailyDuaSchedule: dailyDuaSchedule, now: now)
        let currentPrayer = entries.first(where: { $0.date <= now })?.prayer
        let readDiagnostic: [String: Any] = [
            "readAtMs": Int64(now.timeIntervalSince1970 * 1_000),
            "appGroupAvailable": defaults != nil,
            "timelineKeyPresent": json != nil,
            "decodedPrayerCount": prayers.count,
            "timelineDecoded": !prayers.isEmpty,
            "nextPrayerName": currentPrayer?.name ?? "",
            "nextPrayerTime": currentPrayer?.timeLabel ?? ""
        ]
        if let diagnosticData = try? JSONSerialization.data(withJSONObject: readDiagnostic),
           let diagnostic = String(data: diagnosticData, encoding: .utf8) {
            defaults?.set(diagnostic, forKey: widgetReadDiagnosticKey)
        }
        let nextDayRefresh = Calendar.current.date(
            byAdding: .day,
            value: 1,
            to: Calendar.current.startOfDay(for: now)
        ) ?? now.addingTimeInterval(24 * 60 * 60)
        let refreshDate = currentPrayer == nil
            ? now.addingTimeInterval(30 * 60)
            : nextDayRefresh
        return Timeline(entries: entries, policy: .after(refreshDate))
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
        case .systemMedium:
            VStack(alignment: .leading, spacing: 5) {
                HStack {
                    Text("Next prayer")
                        .font(.caption)
                        .foregroundStyle(.white.opacity(0.8))
                    Spacer(minLength: 4)
                    if let prayer = entry.prayer {
                        Text(verbatim: "\(prayer.name) · \(prayer.timeLabel)")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(gold)
                            .widgetAccentable()
                    }
                }
                if let dua = entry.dua, let url = dailyDuaURL(for: dua) {
                    Link(destination: url) {
                        VStack(spacing: 3) {
                            Text(verbatim: dua.arabicText)
                                .font(.system(size: 17, weight: .regular, design: .serif))
                                .multilineTextAlignment(.center)
                                .environment(\.layoutDirection, .rightToLeft)
                                .frame(maxWidth: .infinity)
                                .fixedSize(horizontal: false, vertical: true)
                            Text(verbatim: dua.translation)
                                .font(.system(size: 10.5))
                                .multilineTextAlignment(.center)
                                .frame(maxWidth: .infinity)
                                .fixedSize(horizontal: false, vertical: true)
                            Text(verbatim: "\(dua.source) · \(dua.reference)")
                                .font(.system(size: 8))
                                .foregroundStyle(.white.opacity(0.72))
                                .multilineTextAlignment(.center)
                                .frame(maxWidth: .infinity)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                        .foregroundStyle(.white)
                    }
                    .buttonStyle(.plain)
                } else if let prayer = entry.prayer {
                    Text(verbatim: "\(prayer.name) · \(prayer.timeLabel)")
                        .font(.headline)
                        .foregroundStyle(gold)
                } else {
                    Text("Open Qibla Time")
                        .font(.caption)
                        .foregroundStyle(gold)
                }
            }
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

    private func dailyDuaURL(for dua: DailyDuaWidgetItem) -> URL? {
        var components = URLComponents()
        components.scheme = "qiblatime"
        components.host = "daily-dua"
        components.queryItems = [
            URLQueryItem(name: "id", value: dua.id),
            URLQueryItem(name: "homeWidget", value: nil),
        ]
        return components.url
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
