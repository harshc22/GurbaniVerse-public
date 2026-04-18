//
//  GurbaniVerseApp.swift
//  GurbaniVerse
//
//  Created by Harsh Chinjer on 2025-12-20.
//

import SwiftUI
import BackgroundTasks
import WidgetKit
import UserNotifications
import UIKit

@main
struct GurbaniVerseApp: App {
    @Environment(\.scenePhase) private var scenePhase
    @UIApplicationDelegateAdaptor(NotificationAppDelegate.self) private var notificationAppDelegate

    init() {
        BGTaskScheduler.shared.register(forTaskWithIdentifier: AppRefreshTask.identifier, using: nil) { task in
            guard let refreshTask = task as? BGAppRefreshTask else {
                task.setTaskCompleted(success: false)
                return
            }
            AppRefreshTask.handle(refreshTask: refreshTask)
        }
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
        }
        .onChange(of: scenePhase) { _, newPhase in
            switch newPhase {
            case .background:
                AppReviewPrompter.cancelPendingPrompt()
                AppRefreshTask.schedule()
                Task {
                    await VerseNotificationScheduler.rescheduleIfNeededFromSettings()
                }
            case .active:
                AppReviewPrompter.recordAppSession()
                VerseStore.persistVerse(for: Date())
                WidgetCenter.shared.reloadTimelines(ofKind: SharedAppConfig.widgetKind)
                Task {
                    await VerseNotificationScheduler.bootstrapDefaultIfNeeded()
                    await VerseNotificationScheduler.rescheduleIfNeededFromSettings()
                }
            default:
                break
            }
        }
    }
}

final class NotificationAppDelegate: NSObject, UIApplicationDelegate, UNUserNotificationCenterDelegate {
    func application(
        _ application: UIApplication,
        didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]? = nil
    ) -> Bool {
        UNUserNotificationCenter.current().delegate = self
        return true
    }

    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification,
        withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void
    ) {
        completionHandler([.banner, .list, .sound])
    }
}

enum AppRefreshTask {
    static let identifier = SharedAppConfig.backgroundRefreshTaskIdentifier

    static func schedule() {
        let request = BGAppRefreshTaskRequest(identifier: identifier)
        let now = Date()
        let nextRefresh = Calendar.current.nextDate(
            after: now,
            matching: DateComponents(
                hour: SharedAppConfig.dailyRefreshHour,
                minute: SharedAppConfig.dailyRefreshMinute
            ),
            matchingPolicy: .nextTime
        ) ?? now.addingTimeInterval(60 * 60 * 12)
        request.earliestBeginDate = nextRefresh
        do {
            try BGTaskScheduler.shared.submit(request)
        } catch {
            // If scheduling fails, the widget will still update on next app open.
        }
    }

    static func handle(refreshTask: BGAppRefreshTask) {
        schedule()

        refreshTask.expirationHandler = {
            refreshTask.setTaskCompleted(success: false)
        }

        VerseStore.persistVerse(for: Date())
        WidgetCenter.shared.reloadTimelines(ofKind: SharedAppConfig.widgetKind)
        Task {
            await VerseNotificationScheduler.rescheduleIfNeededFromSettings()
        }
        refreshTask.setTaskCompleted(success: true)
    }
}
