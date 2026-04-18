# GurbaniVerse

GurbaniVerse is a SwiftUI iOS app with a WidgetKit extension that presents a daily verse in a calm, editorial-style reading experience. The app keeps the main screen focused on the verse itself while syncing language preferences, favorites, notifications, and widget state across the app and home screen.

This repository is source-available for viewing only. No permission is granted to use, copy, modify, or distribute the code or assets without prior written permission.

## Highlights

- Daily verse presentation with a consistent day rollover and background refresh flow
- Home screen widget support with shared data between the app and widget extension
- Translation switching for English, Punjabi, and Spanish
- Optional transliteration display across both app and widget
- Favorite verse saving backed by shared app storage
- Local daily notifications for new verse availability
- Share composer with multiple visual themes for exporting verse cards
- Native SwiftUI settings flow for widget setup, support links, and privacy links

## Built With

- SwiftUI for the main app interface
- WidgetKit for the widget extension
- BackgroundTasks for daily refresh scheduling
- UserNotifications for local verse alerts
- Shared models and app-group storage for app/widget coordination

## Project Structure

- `GurbaniVerse/` contains the iOS app UI, settings, sharing flow, favorites, notifications, and verse loading
- `GurbaniVerseWidget/` contains the widget timeline provider and widget views
- `Shared/` contains shared models and configuration used by both targets
- `Tests/` contains Swift package tests for shared logic
- `Package.swift` exposes the shared models as a package target for testability

## Running The Project

1. Open `GurbaniVerse.xcodeproj` in Xcode.
2. Replace the placeholder bundle IDs, app group, background task identifier, and signing settings with your own values.
3. Add your own licensed dataset to `GurbaniVerseDaily.json`.
4. Build the `GurbaniVerse` app target and `GurbaniVerseWidgetExtension` target.

## Public Repo Note

This public repository ships with a placeholder `GurbaniVerseDaily.json` and sanitized project identifiers. The app code, widget code, and shared logic are intact, but the original private verse dataset is intentionally not included.
