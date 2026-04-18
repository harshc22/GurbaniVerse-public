//
//  VerseModels.swift
//  GurbaniVerse
//
//  Shared models used by app and widget targets.
//

import Foundation

enum SharedAppConfig {
    static let appGroupSuiteName = "group.com.example.GurbaniVerse"
    static let sharedVerseKey = "dailyVerse"
    static let favoriteVerseIDsKey = "favoriteVerseIDs"
    static let translationLanguageKey = "translationLanguage"
    static let transliterationEnabledKey = "transliterationEnabled"
    static let dailyNotificationsEnabledKey = "dailyNotificationsEnabled"
    static let widgetKind = "GurbaniVerseWidget"
    static let backgroundRefreshTaskIdentifier = "com.example.GurbaniVerse.refresh"
    static let verseDayRolloverHour = 6
    static let verseDayRolloverMinute = 0
    static let dailyNotificationHour = verseDayRolloverHour
    static let dailyNotificationMinute = verseDayRolloverMinute
    static let dailyRefreshHour = verseDayRolloverHour
    static let dailyRefreshMinute = verseDayRolloverMinute
}

enum VerseDayRollover {
    static func startOfVerseDay(for date: Date, calendar: Calendar = .current) -> Date {
        let startOfToday = calendar.startOfDay(for: date)
        guard let rolloverDate = calendar.date(
            bySettingHour: SharedAppConfig.verseDayRolloverHour,
            minute: SharedAppConfig.verseDayRolloverMinute,
            second: 0,
            of: startOfToday
        ) else {
            return startOfToday
        }

        guard date < rolloverDate else {
            return startOfToday
        }
        return calendar.date(byAdding: .day, value: -1, to: startOfToday) ?? startOfToday
    }
}

struct Verse: Decodable, Hashable {
    let id: Int
    let english: String
    let gurmukhi: String
    let transliteration: String?
    let punjabi: String?
    let spanish: String?
    let sourceID: String?
    let pageNo: Int?
    let lineNo: Int?

    enum CodingKeys: String, CodingKey {
        case id = "ID"
        case english = "English"
        case gurmukhi = "GurmukhiUni"
        case transliteration = "Transliteration"
        case punjabi = "PunjabiUni"
        case spanish = "Spanish"
        case sourceID = "SourceID"
        case pageNo = "PageNo"
        case lineNo = "LineNo"
    }

    init(
        id: Int,
        english: String,
        gurmukhi: String,
        transliteration: String? = nil,
        punjabi: String?,
        spanish: String?,
        sourceID: String?,
        pageNo: Int?,
        lineNo: Int?
    ) {
        self.id = id
        self.english = english
        self.gurmukhi = gurmukhi
        self.transliteration = transliteration
        self.punjabi = punjabi
        self.spanish = spanish
        self.sourceID = sourceID
        self.pageNo = pageNo
        self.lineNo = lineNo
    }

    var cleanedTransliteration: String? {
        guard let transliteration else { return nil }
        let trimmed = transliteration.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? nil : trimmed
    }

    func translation(for language: TranslationLanguage) -> String {
        switch language {
        case .english:
            return english
        case .punjabi:
            return punjabi ?? english
        case .spanish:
            return spanish ?? english
        }
    }

    func sourceLine(for language: TranslationLanguage) -> String? {
        let labels = language.sourceLabels
        var components: [String] = []
        if let pageNo {
            components.append("\(labels.page) \(pageNo)")
        }
        if let lineNo {
            components.append("\(labels.line) \(lineNo)")
        }
        return components.isEmpty ? nil : components.joined(separator: ": ")
    }
}

struct SharedVerse: Codable, Hashable {
    let id: Int
    let english: String
    let gurmukhi: String
    let transliteration: String?
    let punjabi: String?
    let spanish: String?
    let sourceID: String?
    let pageNo: Int?
    let lineNo: Int?
    let date: Date

    init(from verse: Verse, date: Date) {
        id = verse.id
        english = verse.english
        gurmukhi = verse.gurmukhi
        transliteration = verse.transliteration
        punjabi = verse.punjabi
        spanish = verse.spanish
        sourceID = verse.sourceID
        pageNo = verse.pageNo
        lineNo = verse.lineNo
        self.date = date
    }

    var verse: Verse {
        Verse(
            id: id,
            english: english,
            gurmukhi: gurmukhi,
            transliteration: transliteration,
            punjabi: punjabi,
            spanish: spanish,
            sourceID: sourceID,
            pageNo: pageNo,
            lineNo: lineNo
        )
    }
}

enum TranslationLanguage: String, CaseIterable, Identifiable, Codable, Hashable {
    case english
    case punjabi
    case spanish

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .english:
            return "English"
        case .punjabi:
            return "Punjabi"
        case .spanish:
            return "Spanish"
        }
    }

    var sourceLabels: (page: String, line: String) {
        switch self {
        case .english:
            return (page: "Page", line: "Line")
        case .punjabi:
            return (page: "ਅੰਗ", line: "ਪੰਕਤੀ")
        case .spanish:
            return (page: "Pagina", line: "Linea")
        }
    }
}
