//
//  VerseNotificationScheduler.swift
//  GurbaniVerse
//
//  Schedules local notifications for daily verse updates.
//

import Foundation
import UserNotifications

enum VerseNotificationScheduler {
    static let enabledKey = SharedAppConfig.dailyNotificationsEnabledKey

    private static let requestIDPrefix = "dailyVerse."
    private static let debugRequestID = "gurbaniVerse.debugTest"
    private static let scheduledDayCount = 45

    static func setEnabled(_ enabled: Bool) async -> Bool {
        guard enabled else {
            setStoredEnabled(false)
            await clearScheduledNotifications()
            return true
        }

        let center = UNUserNotificationCenter.current()
        do {
            let granted = try await center.requestAuthorization(options: [.alert, .sound])
            guard granted else {
                setStoredEnabled(false)
                await clearScheduledNotifications(center: center)
                return false
            }
            setStoredEnabled(true)
            await rescheduleIfNeededFromSettings()
            return true
        } catch {
            setStoredEnabled(false)
            await clearScheduledNotifications(center: center)
            return false
        }
    }

    static func rescheduleIfNeededFromSettings() async {
        guard notificationsEnabled else {
            await clearScheduledNotifications()
            return
        }

        let center = UNUserNotificationCenter.current()
        let settings = await center.notificationSettings()
        guard settings.authorizationStatus == .authorized || settings.authorizationStatus == .provisional else {
            setStoredEnabled(false)
            await clearScheduledNotifications(center: center)
            return
        }

        await clearScheduledNotifications(center: center)

        let requests = makeDailyRequests()
        for request in requests {
            try? await add(request, to: center)
        }
    }

    static func bootstrapDefaultIfNeeded() async {
        guard sharedDefaults.object(forKey: enabledKey) == nil else { return }
        _ = await setEnabled(true)
    }

#if DEBUG
    static func scheduleDebugTestNotification(after seconds: TimeInterval = 10) async -> Bool {
        let center = UNUserNotificationCenter.current()
        do {
            let granted = try await center.requestAuthorization(options: [.alert, .sound])
            guard granted else { return false }

            center.removePendingNotificationRequests(withIdentifiers: [debugRequestID])

            let content = UNMutableNotificationContent()
            content.title = "New verse is available"
            content.body = "Check it out in Gurbani Verse (Test)"
            content.sound = .default
            content.threadIdentifier = "daily-verse"

            let trigger = UNTimeIntervalNotificationTrigger(timeInterval: max(1, seconds), repeats: false)
            let request = UNNotificationRequest(identifier: debugRequestID, content: content, trigger: trigger)
            try await add(request, to: center)
            return true
        } catch {
            return false
        }
    }
#endif

    private static var notificationsEnabled: Bool {
        guard sharedDefaults.object(forKey: enabledKey) != nil else { return false }
        return sharedDefaults.bool(forKey: enabledKey)
    }

    private static func setStoredEnabled(_ enabled: Bool) {
        sharedDefaults.set(enabled, forKey: enabledKey)
    }

    private static func makeDailyRequests(now: Date = Date()) -> [UNNotificationRequest] {
        guard VerseStore.count > 0 else { return [] }

        let calendar = Calendar.current
        let startOfToday = calendar.startOfDay(for: now)
        var requests: [UNNotificationRequest] = []
        requests.reserveCapacity(scheduledDayCount)

        for dayOffset in 0..<scheduledDayCount {
            guard let day = calendar.date(byAdding: .day, value: dayOffset, to: startOfToday),
                  let triggerDate = calendar.date(
                    bySettingHour: SharedAppConfig.dailyNotificationHour,
                    minute: SharedAppConfig.dailyNotificationMinute,
                    second: 0,
                    of: day
                  ),
                  triggerDate > now,
                  let verse = VerseStore.verse(for: triggerDate)
            else {
                continue
            }

            let content = makeContent(for: verse)
            let triggerComponents = calendar.dateComponents([.year, .month, .day, .hour, .minute], from: triggerDate)
            let trigger = UNCalendarNotificationTrigger(dateMatching: triggerComponents, repeats: false)
            let identifier = requestIDPrefix + dayIdentifier(for: day, calendar: calendar)
            let request = UNNotificationRequest(identifier: identifier, content: content, trigger: trigger)
            requests.append(request)
        }

        return requests
    }

    private static func makeContent(for verse: Verse) -> UNMutableNotificationContent {
        let content = UNMutableNotificationContent()
        content.title = "New verse is available"
        content.body = "Check it out in Gurbani Verse"
        content.sound = .default
        content.threadIdentifier = "daily-verse"
        content.userInfo = ["verseID": verse.id]
        return content
    }

    private static var sharedDefaults: UserDefaults {
        UserDefaults(suiteName: VerseStore.sharedSuiteName) ?? .standard
    }

    private static func dayIdentifier(for date: Date, calendar: Calendar) -> String {
        let components = calendar.dateComponents([.year, .month, .day], from: date)
        let year = components.year ?? 0
        let month = components.month ?? 0
        let day = components.day ?? 0
        return String(format: "%04d%02d%02d", year, month, day)
    }

    private static func clearScheduledNotifications(center: UNUserNotificationCenter = .current()) async {
        let pendingIDs = await pendingVerseNotificationIDs(center: center)
        if !pendingIDs.isEmpty {
            center.removePendingNotificationRequests(withIdentifiers: pendingIDs)
        }

        let deliveredIDs = await deliveredVerseNotificationIDs(center: center)
        if !deliveredIDs.isEmpty {
            center.removeDeliveredNotifications(withIdentifiers: deliveredIDs)
        }
    }

    private static func pendingVerseNotificationIDs(center: UNUserNotificationCenter) async -> [String] {
        let requests = await withCheckedContinuation { continuation in
            center.getPendingNotificationRequests { continuation.resume(returning: $0) }
        }
        return requests
            .map(\.identifier)
            .filter { $0.hasPrefix(requestIDPrefix) }
    }

    private static func deliveredVerseNotificationIDs(center: UNUserNotificationCenter) async -> [String] {
        let notifications = await withCheckedContinuation { continuation in
            center.getDeliveredNotifications { continuation.resume(returning: $0) }
        }
        return notifications
            .map(\.request.identifier)
            .filter { $0.hasPrefix(requestIDPrefix) }
    }

    private static func add(_ request: UNNotificationRequest, to center: UNUserNotificationCenter) async throws {
        try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Void, Error>) in
            center.add(request) { error in
                if let error {
                    continuation.resume(throwing: error)
                } else {
                    continuation.resume(returning: ())
                }
            }
        }
    }
}
