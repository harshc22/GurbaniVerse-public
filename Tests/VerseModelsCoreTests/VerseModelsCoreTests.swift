import XCTest
@testable import VerseModelsCore

final class VerseModelsCoreTests: XCTestCase {
    func testEnglishTranslationUsesEnglishField() {
        let verse = makeVerse(
            english: "One creator",
            punjabi: "ਇੱਕ ਰਚਨਹਾਰ",
            spanish: "Un creador"
        )

        XCTAssertEqual(verse.translation(for: .english), "One creator")
    }

    func testPunjabiTranslationFallsBackToEnglish() {
        let verse = makeVerse(
            english: "One creator",
            punjabi: nil,
            spanish: "Un creador"
        )

        XCTAssertEqual(verse.translation(for: .punjabi), "One creator")
    }

    func testSpanishTranslationFallsBackToEnglish() {
        let verse = makeVerse(
            english: "One creator",
            punjabi: "ਇੱਕ ਰਚਨਹਾਰ",
            spanish: nil
        )

        XCTAssertEqual(verse.translation(for: .spanish), "One creator")
    }

    func testEnglishSourceLineUsesEnglishLabels() {
        let verse = makeVerse(pageNo: 12, lineNo: 3)

        XCTAssertEqual(verse.sourceLine(for: .english), "Page 12: Line 3")
    }

    func testPunjabiSourceLineUsesPunjabiLabels() {
        let verse = makeVerse(pageNo: 12, lineNo: 3)

        XCTAssertEqual(verse.sourceLine(for: .punjabi), "ਅੰਗ 12: ਪੰਕਤੀ 3")
    }

    func testSpanishSourceLineUsesSpanishLabels() {
        let verse = makeVerse(pageNo: 12, lineNo: 3)

        XCTAssertEqual(verse.sourceLine(for: .spanish), "Pagina 12: Linea 3")
    }

    func testSourceLineHandlesMissingPageOrLine() {
        XCTAssertEqual(makeVerse(pageNo: 8, lineNo: nil).sourceLine(for: .english), "Page 8")
        XCTAssertEqual(makeVerse(pageNo: nil, lineNo: 5).sourceLine(for: .english), "Line 5")
        XCTAssertNil(makeVerse(pageNo: nil, lineNo: nil).sourceLine(for: .english))
    }

    func testSharedVerseRoundTripPreservesVerseData() {
        let verse = makeVerse(
            english: "Truth",
            punjabi: "ਸਚੁ",
            spanish: "Verdad",
            pageNo: 1,
            lineNo: 2
        )
        let date = Date(timeIntervalSince1970: 1_737_000_000)
        let shared = SharedVerse(from: verse, date: date)

        XCTAssertEqual(shared.verse, verse)
        XCTAssertEqual(shared.date, date)
    }

    func testTranslationLanguageDisplayNames() {
        XCTAssertEqual(TranslationLanguage.english.displayName, "English")
        XCTAssertEqual(TranslationLanguage.punjabi.displayName, "Punjabi")
        XCTAssertEqual(TranslationLanguage.spanish.displayName, "Spanish")
    }

    func testDailyNotificationIsHardcodedToSixAM() {
        XCTAssertEqual(SharedAppConfig.dailyNotificationHour, 6)
        XCTAssertEqual(SharedAppConfig.dailyNotificationMinute, 0)
    }

    func testFavoriteVerseKeyConfigured() {
        XCTAssertEqual(SharedAppConfig.favoriteVerseIDsKey, "favoriteVerseIDs")
    }

    func testDailyRefreshIsHardcodedToSixAM() {
        XCTAssertEqual(SharedAppConfig.dailyRefreshHour, 6)
        XCTAssertEqual(SharedAppConfig.dailyRefreshMinute, 0)
    }

    func testVerseDayRolloverUsesPreviousDayBeforeSixAM() {
        let calendar = utcCalendar()
        let date = calendar.date(from: DateComponents(year: 2026, month: 3, day: 10, hour: 5, minute: 59))!
        let verseDay = VerseDayRollover.startOfVerseDay(for: date, calendar: calendar)
        let components = calendar.dateComponents([.year, .month, .day], from: verseDay)

        XCTAssertEqual(components.year, 2026)
        XCTAssertEqual(components.month, 3)
        XCTAssertEqual(components.day, 9)
    }

    func testVerseDayRolloverUsesSameDayAtSixAM() {
        let calendar = utcCalendar()
        let date = calendar.date(from: DateComponents(year: 2026, month: 3, day: 10, hour: 6, minute: 0))!
        let verseDay = VerseDayRollover.startOfVerseDay(for: date, calendar: calendar)
        let components = calendar.dateComponents([.year, .month, .day], from: verseDay)

        XCTAssertEqual(components.year, 2026)
        XCTAssertEqual(components.month, 3)
        XCTAssertEqual(components.day, 10)
    }

    private func makeVerse(
        english: String = "Sample english",
        punjabi: String? = "Sample punjabi",
        spanish: String? = "Sample spanish",
        pageNo: Int? = 1,
        lineNo: Int? = 1
    ) -> Verse {
        Verse(
            id: 1,
            english: english,
            gurmukhi: "ਸੈਂਪਲ ਗੁਰਮੁਖੀ",
            punjabi: punjabi,
            spanish: spanish,
            sourceID: "G",
            pageNo: pageNo,
            lineNo: lineNo
        )
    }

    private func utcCalendar() -> Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0)!
        return calendar
    }
}
