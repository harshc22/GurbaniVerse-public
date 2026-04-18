//
//  AppReviewPrompter.swift
//  GurbaniVerse
//
//  Tracks lightweight engagement signals and requests an App Store review
//  only after the user has had enough time to form an opinion.
//

import Foundation
import StoreKit
import UIKit

@MainActor
enum AppReviewPrompter {
    // Daily verse apps benefit from a slower ask: roughly a week of use,
    // several active days, and a couple of positive actions.
    private static let minimumSessionsBeforeFirstPrompt = 8
    private static let minimumActiveDaysBeforeFirstPrompt = 4
    private static let minimumDaysSinceFirstSessionBeforePrompt = 7
    private static let minimumPositiveActionsBeforeFirstPrompt = 2
    private static let minimumDaysBetweenPrompts = 120
    private static let minimumSessionsBetweenPrompts = 12
    private static let minimumPositiveActionsBetweenPrompts = 1
    private static let maximumPromptCount = 3
    private static let minimumSessionGap: TimeInterval = 30 * 60
    private static let storageKey = "appReviewPromptState"

    private static var pendingPromptTask: Task<Void, Never>?

    static func recordAppSession(on date: Date = Date()) {
        var state = loadState()

        if state.firstSessionDate == nil {
            state.firstSessionDate = date
        }

        if shouldCountSession(for: date, lastSessionDate: state.lastSessionDate) {
            state.sessionCount += 1
            state.lastSessionDate = date
        }

        let activeDay = Calendar.current.startOfDay(for: date)
        if let lastActiveDay = state.lastActiveDay {
            if !Calendar.current.isDate(lastActiveDay, inSameDayAs: activeDay) {
                state.activeDayCount += 1
                state.lastActiveDay = activeDay
            }
        } else {
            state.activeDayCount = 1
            state.lastActiveDay = activeDay
        }

        saveState(state)
    }

    static func recordPositiveActionAndSchedulePrompt(on date: Date = Date()) {
        var state = loadState()
        state.positiveActionCount += 1
        saveState(state)
        schedulePromptIfEligible(on: date)
    }

    static func cancelPendingPrompt() {
        pendingPromptTask?.cancel()
        pendingPromptTask = nil
    }

    private static func schedulePromptIfEligible(on date: Date = Date()) {
        pendingPromptTask?.cancel()

        guard shouldPrompt(loadState(), on: date) else {
            pendingPromptTask = nil
            return
        }

        pendingPromptTask = Task { @MainActor in
            try? await Task.sleep(nanoseconds: 1_500_000_000)
            guard !Task.isCancelled else { return }
            guard shouldPrompt(loadState(), on: Date()) else { return }
            guard let scene = foregroundActiveWindowScene() else { return }

            SKStoreReviewController.requestReview(in: scene)
            markPromptRequested(on: Date())
        }
    }

    private static func shouldPrompt(_ state: State, on date: Date) -> Bool {
        guard state.promptCount < maximumPromptCount else { return false }
        guard state.sessionCount >= minimumSessionsBeforeFirstPrompt else { return false }
        guard state.activeDayCount >= minimumActiveDaysBeforeFirstPrompt else { return false }
        guard state.positiveActionCount >= minimumPositiveActionsBeforeFirstPrompt else { return false }
        guard let firstSessionDate = state.firstSessionDate else { return false }
        guard daysBetween(firstSessionDate, date) >= minimumDaysSinceFirstSessionBeforePrompt else { return false }

        if let lastPromptDate = state.lastPromptDate {
            guard daysBetween(lastPromptDate, date) >= minimumDaysBetweenPrompts else { return false }
            guard state.sessionCount - state.sessionCountAtLastPrompt >= minimumSessionsBetweenPrompts else { return false }
            guard state.positiveActionCount - state.positiveActionCountAtLastPrompt >= minimumPositiveActionsBetweenPrompts else {
                return false
            }
        }

        return true
    }

    private static func markPromptRequested(on date: Date) {
        var state = loadState()
        state.promptCount += 1
        state.lastPromptDate = date
        state.sessionCountAtLastPrompt = state.sessionCount
        state.positiveActionCountAtLastPrompt = state.positiveActionCount
        saveState(state)
        pendingPromptTask = nil
    }

    private static func shouldCountSession(for date: Date, lastSessionDate: Date?) -> Bool {
        guard let lastSessionDate else {
            return true
        }
        return date.timeIntervalSince(lastSessionDate) >= minimumSessionGap
    }

    private static func daysBetween(_ startDate: Date, _ endDate: Date) -> Int {
        let calendar = Calendar.current
        let startDay = calendar.startOfDay(for: startDate)
        let endDay = calendar.startOfDay(for: endDate)
        return calendar.dateComponents([.day], from: startDay, to: endDay).day ?? 0
    }

    private static func foregroundActiveWindowScene() -> UIWindowScene? {
        UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }
            .first { $0.activationState == .foregroundActive }
    }

    private static func loadState() -> State {
        guard
            let data = UserDefaults.standard.data(forKey: storageKey),
            let state = try? JSONDecoder().decode(State.self, from: data)
        else {
            return State()
        }

        return state
    }

    private static func saveState(_ state: State) {
        guard let data = try? JSONEncoder().encode(state) else { return }
        UserDefaults.standard.set(data, forKey: storageKey)
    }
}

private struct State: Codable {
    var firstSessionDate: Date?
    var lastSessionDate: Date?
    var lastActiveDay: Date?
    var sessionCount = 0
    var activeDayCount = 0
    var positiveActionCount = 0
    var promptCount = 0
    var lastPromptDate: Date?
    var sessionCountAtLastPrompt = 0
    var positiveActionCountAtLastPrompt = 0
}
