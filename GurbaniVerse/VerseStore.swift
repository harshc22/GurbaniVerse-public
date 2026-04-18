//
//  VerseStore.swift
//  GurbaniVerse
//
//  Created by Harsh Chinjer on 2025-12-20.
//

import Foundation
import os

enum VerseStore {
    private static let cachedVerses: [Verse] = {
        guard let url = Bundle.main.url(forResource: "GurbaniVerseDaily", withExtension: "json") else {
            logger.error("GurbaniVerseDaily.json is missing from app bundle.")
            return []
        }
        do {
            let data = try Data(contentsOf: url)
            return try JSONDecoder().decode([Verse].self, from: data)
        } catch {
            logger.error("Failed to load verses: \(error.localizedDescription)")
            return []
        }
    }()
    private static let cachedVersesByID: [Int: Verse] = {
        var result: [Int: Verse] = [:]
        for verse in cachedVerses {
            result[verse.id] = verse
        }
        return result
    }()
    static let sharedSuiteName = SharedAppConfig.appGroupSuiteName
    private static let sharedVerseKey = SharedAppConfig.sharedVerseKey
    private static let logger = Logger(subsystem: Bundle.main.bundleIdentifier ?? "GurbaniVerse", category: "VerseStore")

    static func loadVerses() -> [Verse] {
        cachedVerses
    }

    static var count: Int {
        loadVerses().count
    }

    static func verse(withID id: Int) -> Verse? {
        cachedVersesByID[id]
    }

    static func verse(for date: Date) -> Verse? {
        let verses = loadVerses()
        guard !verses.isEmpty else { return nil }
        let calendar = Calendar.current
        let startOfVerseDay = VerseDayRollover.startOfVerseDay(for: date, calendar: calendar)
        let reference = calendar.startOfDay(for: Date(timeIntervalSinceReferenceDate: 0))
        let dayOffset = calendar.dateComponents([.day], from: reference, to: startOfVerseDay).day ?? 0
        let index = (dayOffset % verses.count + verses.count) % verses.count
        return verses[index]
    }

    static func persistVerse(for date: Date) {
        guard let verse = verse(for: date) else {
            logger.error("Unable to persist verse because no verse was resolved for date.")
            return
        }
        let startOfVerseDay = VerseDayRollover.startOfVerseDay(for: date)
        let shared = SharedVerse(from: verse, date: startOfVerseDay)
        guard let data = try? JSONEncoder().encode(shared) else {
            logger.error("Unable to encode shared verse payload.")
            return
        }
        guard let defaults = UserDefaults(suiteName: sharedSuiteName) else {
            logger.error("Unable to access shared defaults for suite \(sharedSuiteName, privacy: .public).")
            return
        }
        defaults.set(data, forKey: sharedVerseKey)
    }
}
