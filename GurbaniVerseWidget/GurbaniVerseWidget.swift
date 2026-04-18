//
//  GurbaniVerseWidget.swift
//  GurbaniVerseWidget
//
//  Created by Harsh Chinjer on 2025-12-21.
//

import WidgetKit
import SwiftUI
import os

enum VerseStore {
    private static let cachedVerses: [Verse] = {
        guard let url = Bundle.main.url(forResource: "GurbaniVerseDaily", withExtension: "json") else {
            logger.error("GurbaniVerseDaily.json is missing from widget bundle.")
            return []
        }
        do {
            let data = try Data(contentsOf: url)
            return try JSONDecoder().decode([Verse].self, from: data)
        } catch {
            logger.error("Failed to decode widget verses: \(error.localizedDescription)")
            return []
        }
    }()
    private static let sharedSuiteName = SharedAppConfig.appGroupSuiteName
    private static let sharedVerseKey = SharedAppConfig.sharedVerseKey
    private static let logger = Logger(subsystem: Bundle.main.bundleIdentifier ?? "GurbaniVerseWidget", category: "VerseStore")

    static func verse(for date: Date) -> Verse? {
        if let shared = sharedVerse(for: date) {
            return shared
        }
        return verseFromJSON(for: date)
    }

    private static func sharedVerse(for date: Date) -> Verse? {
        let calendar = Calendar.current
        let verseDayStart = VerseDayRollover.startOfVerseDay(for: date, calendar: calendar)
        guard let data = UserDefaults(suiteName: sharedSuiteName)?.data(forKey: sharedVerseKey),
              let shared = try? JSONDecoder().decode(SharedVerse.self, from: data),
              calendar.isDate(shared.date, inSameDayAs: verseDayStart)
        else { return nil }
        return shared.verse
    }

    private static func verseFromJSON(for date: Date) -> Verse? {
        let verses = loadVerses()
        guard !verses.isEmpty else { return nil }
        let calendar = Calendar.current
        let startOfVerseDay = VerseDayRollover.startOfVerseDay(for: date, calendar: calendar)
        let reference = calendar.startOfDay(for: Date(timeIntervalSinceReferenceDate: 0))
        let dayOffset = calendar.dateComponents([.day], from: reference, to: startOfVerseDay).day ?? 0
        let index = (dayOffset % verses.count + verses.count) % verses.count
        return verses[index]
    }

    private static func loadVerses() -> [Verse] {
        cachedVerses
    }
}

enum SharedSettings {
    private static let sharedSuiteName = SharedAppConfig.appGroupSuiteName
    private static let languageKey = SharedAppConfig.translationLanguageKey
    private static let transliterationEnabledKey = SharedAppConfig.transliterationEnabledKey

    static func language() -> TranslationLanguage? {
        guard let rawValue = UserDefaults(suiteName: sharedSuiteName)?.string(forKey: languageKey) else {
            return nil
        }
        return TranslationLanguage(rawValue: rawValue)
    }

    static func transliterationEnabled() -> Bool {
        UserDefaults(suiteName: sharedSuiteName)?.bool(forKey: transliterationEnabledKey) ?? false
    }
}

struct Provider: TimelineProvider {
    private let timelineDayCount = 30
    private let updateHour = SharedAppConfig.dailyRefreshHour
    private let updateMinute = SharedAppConfig.dailyRefreshMinute

    private var fallbackVerse: Verse {
        Verse(
            id: 0,
            english: "Private verse dataset not included in this public repository.",
            gurmukhi: "ਪ੍ਰਾਈਵੇਟ ਵਰਸ ਡੇਟਾਸੈਟ ਪਬਲਿਕ ਰਿਪੋ ਵਿੱਚ ਸ਼ਾਮਲ ਨਹੀਂ ਹੈ।",
            transliteration: "Private verse dataset public repo vich shamil nahin hai.",
            punjabi: "ਇਸ ਪਬਲਿਕ ਰਿਪੋ ਵਿੱਚ ਪ੍ਰਾਈਵੇਟ ਵਰਸ ਡੇਟਾਸੈਟ ਸ਼ਾਮਲ ਨਹੀਂ ਹੈ।",
            spanish: "El conjunto privado de versos no esta incluido en este repositorio publico.",
            sourceID: nil,
            pageNo: nil,
            lineNo: nil
        )
    }

    func placeholder(in context: Context) -> SimpleEntry {
        let verse = VerseStore.verse(for: Date()) ?? fallbackVerse
        let language = SharedSettings.language() ?? .punjabi
        let transliterationEnabled = SharedSettings.transliterationEnabled()
        return SimpleEntry(date: Date(), verse: verse, language: language, transliterationEnabled: transliterationEnabled)
    }

    func getSnapshot(in context: Context, completion: @escaping (SimpleEntry) -> Void) {
        let verse = VerseStore.verse(for: Date()) ?? fallbackVerse
        let language = SharedSettings.language() ?? .punjabi
        let transliterationEnabled = SharedSettings.transliterationEnabled()
        completion(SimpleEntry(date: Date(), verse: verse, language: language, transliterationEnabled: transliterationEnabled))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<Entry>) -> Void) {
        let currentDate = Date()
        let language = SharedSettings.language() ?? .punjabi
        let transliterationEnabled = SharedSettings.transliterationEnabled()
        let calendar = Calendar.current

        var entries: [SimpleEntry] = []
        let currentVerse = VerseStore.verse(for: currentDate) ?? fallbackVerse
        entries.append(
            SimpleEntry(
                date: currentDate,
                verse: currentVerse,
                language: language,
                transliterationEnabled: transliterationEnabled
            )
        )

        guard let firstUpdateDate = calendar.nextDate(
            after: currentDate,
            matching: DateComponents(hour: updateHour, minute: updateMinute, second: 0),
            matchingPolicy: .nextTime
        ) else {
            completion(Timeline(entries: entries, policy: .after(currentDate.addingTimeInterval(60 * 60 * 12))))
            return
        }

        let firstUpdateDay = calendar.startOfDay(for: firstUpdateDate)
        for dayOffset in 0..<timelineDayCount {
            guard let day = calendar.date(byAdding: .day, value: dayOffset, to: firstUpdateDay),
                  let entryDate = calendar.date(bySettingHour: updateHour, minute: updateMinute, second: 0, of: day)
            else {
                continue
            }
            let verse = VerseStore.verse(for: entryDate) ?? fallbackVerse
            entries.append(
                SimpleEntry(
                    date: entryDate,
                    verse: verse,
                    language: language,
                    transliterationEnabled: transliterationEnabled
                )
            )
        }

        completion(Timeline(entries: entries, policy: .atEnd))
    }

//    func relevances() async -> WidgetRelevances<Void> {
//        // Generate a list containing the contexts this widget is relevant in.
//    }
}

struct SimpleEntry: TimelineEntry {
    let date: Date
    let verse: Verse
    let language: TranslationLanguage
    let transliterationEnabled: Bool
}

struct GurbaniVerseWidgetEntryView: View {
    var entry: Provider.Entry
    @Environment(\.widgetFamily) private var family

    var body: some View {
        if family == .accessoryRectangular {
            accessoryRectangularVerse
        } else {
            VStack(alignment: .leading, spacing: layout.spacing) {
                primaryVerseText

                Rectangle()
                    .fill(Color.secondary.opacity(0.28))
                    .frame(height: 1)

                VStack(alignment: .leading, spacing: max(2, layout.spacing - 3)) {
                    Text(entry.verse.translation(for: entry.language))
                        .font(.system(size: layout.translationSize))
                        .foregroundStyle(.secondary)
                        .lineLimit(effectiveTranslationLineLimit)
                        .minimumScaleFactor(0.75)
                        .lineSpacing(layout.lineSpacing)

                    if let sourceLine = entry.verse.sourceLine(for: entry.language) {
                        Text(sourceLine)
                            .font(.system(size: layout.sourceSize, weight: .medium))
                            .foregroundStyle(.secondary)
                    }
                }
            }
        }
    }

    private var accessoryRectangularVerse: some View {
        Text(entry.verse.gurmukhi)
            .font(.system(size: 16, weight: .semibold))
            .lineLimit(2)
            .minimumScaleFactor(0.6)
            .lineSpacing(1)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
    }

    private var layout: WidgetLayout {
        switch family {
        case .systemSmall:
            return WidgetLayout(
                gurmukhiSize: 16,
                transliterationSize: 12,
                translationSize: 12,
                sourceSize: 9,
                gurmukhiLineLimit: 2,
                translationLineLimit: 2,
                spacing: 5,
                lineSpacing: 1
            )
        case .systemMedium:
            return WidgetLayout(
                gurmukhiSize: 19,
                transliterationSize: 14,
                translationSize: 14,
                sourceSize: 10,
                gurmukhiLineLimit: 3,
                translationLineLimit: 3,
                spacing: 7,
                lineSpacing: 2
            )
        case .systemLarge:
            return WidgetLayout(
                gurmukhiSize: 24,
                transliterationSize: 17,
                translationSize: 17,
                sourceSize: 12,
                gurmukhiLineLimit: 5,
                translationLineLimit: 6,
                spacing: 10,
                lineSpacing: 2
            )
        case .systemExtraLarge:
            return WidgetLayout(
                gurmukhiSize: 30,
                transliterationSize: 20,
                translationSize: 20,
                sourceSize: 13,
                gurmukhiLineLimit: 7,
                translationLineLimit: 8,
                spacing: 12,
                lineSpacing: 3
            )
        default:
            return WidgetLayout(
                gurmukhiSize: 19,
                transliterationSize: 14,
                translationSize: 14,
                sourceSize: 10,
                gurmukhiLineLimit: 3,
                translationLineLimit: 3,
                spacing: 7,
                lineSpacing: 2
            )
        }
    }

    @ViewBuilder
    private var primaryVerseText: some View {
        VStack(alignment: .leading, spacing: max(2, layout.spacing - 2)) {
            gurmukhiText
            if entry.transliterationEnabled, let transliteration = entry.verse.cleanedTransliteration {
                Text(transliteration)
                    .font(.system(size: layout.transliterationSize, weight: .medium))
                    .foregroundStyle(.secondary)
                    .lineLimit(max(1, layout.gurmukhiLineLimit - 1))
                    .minimumScaleFactor(0.75)
                    .lineSpacing(layout.lineSpacing)
            }
        }
    }

    private var effectiveTranslationLineLimit: Int {
        var limit = layout.translationLineLimit
        if entry.transliterationEnabled, entry.verse.cleanedTransliteration != nil {
            limit -= 1
        }
        return max(1, limit)
    }

    private var gurmukhiText: some View {
        Text(entry.verse.gurmukhi)
            .font(.system(size: layout.gurmukhiSize, weight: .semibold))
            .lineLimit(layout.gurmukhiLineLimit)
            .minimumScaleFactor(0.75)
            .lineSpacing(layout.lineSpacing)
    }

}

private struct WidgetLayout {
    let gurmukhiSize: CGFloat
    let transliterationSize: CGFloat
    let translationSize: CGFloat
    let sourceSize: CGFloat
    let gurmukhiLineLimit: Int
    let translationLineLimit: Int
    let spacing: CGFloat
    let lineSpacing: CGFloat
}

struct GurbaniVerseWidget: Widget {
    let kind: String = SharedAppConfig.widgetKind

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: Provider()) { entry in
            if #available(iOS 17.0, *) {
                GurbaniVerseWidgetEntryView(entry: entry)
                    .containerBackground(.fill.tertiary, for: .widget)
            } else {
                GurbaniVerseWidgetEntryView(entry: entry)
                    .padding()
                    .background(Color(uiColor: .tertiarySystemBackground))
            }
        }
        .configurationDisplayName("Gurbani Verse")
        .description("Daily verse from Shri Guru Granth Sahib Ji")
        .supportedFamilies([.systemSmall, .systemMedium, .systemLarge, .accessoryRectangular])
    }
}

#if DEBUG
#Preview(as: .systemMedium) {
    GurbaniVerseWidget()
} timeline: {
    SimpleEntry(
        date: .now,
        verse: Verse(
            id: 0,
            english: "Private verse dataset not included in this public repository.",
            gurmukhi: "ਪ੍ਰਾਈਵੇਟ ਵਰਸ ਡੇਟਾਸੈਟ ਪਬਲਿਕ ਰਿਪੋ ਵਿੱਚ ਸ਼ਾਮਲ ਨਹੀਂ ਹੈ।",
            transliteration: "Private verse dataset public repo vich shamil nahin hai.",
            punjabi: "ਇਸ ਪਬਲਿਕ ਰਿਪੋ ਵਿੱਚ ਪ੍ਰਾਈਵੇਟ ਵਰਸ ਡੇਟਾਸੈਟ ਸ਼ਾਮਲ ਨਹੀਂ ਹੈ।",
            spanish: "El conjunto privado de versos no esta incluido en este repositorio publico.",
            sourceID: nil,
            pageNo: nil,
            lineNo: nil
        ),
        language: .punjabi,
        transliterationEnabled: true
    )
    SimpleEntry(
        date: .now,
        verse: Verse(
            id: 1,
            english: "Add your own licensed dataset locally to restore real app content.",
            gurmukhi: "ਅਸਲੀ ਸਮੱਗਰੀ ਲਈ ਆਪਣਾ ਲਾਇਸੈਂਸਸ਼ੁਦਾ ਡੇਟਾਸੈਟ ਲੋਕਲ ਤੌਰ ਤੇ ਜੋੜੋ।",
            transliteration: "Asli samagri lai apna licensed dataset local taur te jodo.",
            punjabi: "ਅਸਲੀ ਐਪ ਸਮੱਗਰੀ ਲਈ ਆਪਣਾ ਲਾਇਸੈਂਸਸ਼ੁਦਾ ਡੇਟਾਸੈਟ ਲੋਕਲ ਤੌਰ ਤੇ ਜੋੜੋ।",
            spanish: "Agrega tu propio conjunto de datos con licencia para restaurar el contenido real.",
            sourceID: nil,
            pageNo: nil,
            lineNo: nil
        ),
        language: .english,
        transliterationEnabled: false
    )
}
#endif
