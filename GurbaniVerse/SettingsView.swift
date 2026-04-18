//
//  SettingsView.swift
//  GurbaniVerse
//
//  Created by Harsh Chinjer on 2025-12-20.
//

import SwiftUI
import WidgetKit
import UIKit

struct SettingsView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL
    @AppStorage(SharedAppConfig.translationLanguageKey, store: UserDefaults(suiteName: VerseStore.sharedSuiteName) ?? .standard)
    private var translationLanguageRaw = TranslationLanguage.punjabi.rawValue
    @AppStorage(SharedAppConfig.transliterationEnabledKey, store: UserDefaults(suiteName: VerseStore.sharedSuiteName) ?? .standard)
    private var transliterationEnabled = false
    @AppStorage(VerseNotificationScheduler.enabledKey, store: UserDefaults(suiteName: VerseStore.sharedSuiteName) ?? .standard)
    private var dailyNotificationsEnabled = false
    @State private var showingNotificationPermissionAlert = false
    @State private var showingPrivacyPolicyMissingAlert = false
    @State private var showingSupportURLMissingAlert = false
    @State private var showingWidgetGuide = false
#if DEBUG
    @State private var showingDebugNotificationAlert = false
    @State private var debugNotificationMessage = ""
#endif

    private var appVersion: String {
        Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0"
    }

    private func infoURL(forKey key: String) -> URL? {
        guard let rawValue = Bundle.main.object(forInfoDictionaryKey: key) as? String else {
            return nil
        }
        let trimmed = rawValue.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, let url = URL(string: trimmed) else {
            return nil
        }
        let scheme = url.scheme?.lowercased()
        guard scheme == "https" || scheme == "http" else {
            return nil
        }
        return url
    }

    private var privacyPolicyURL: URL? {
        infoURL(forKey: "PrivacyPolicyURL")
    }

    private var supportURL: URL? {
        infoURL(forKey: "SupportURL")
    }

    private func openPrivacyPolicy() {
        guard let privacyPolicyURL else {
            showingPrivacyPolicyMissingAlert = true
            return
        }
        UIApplication.shared.open(privacyPolicyURL, options: [:], completionHandler: nil)
    }

    private func openSupport() {
        guard let supportURL else {
            showingSupportURLMissingAlert = true
            return
        }
        UIApplication.shared.open(supportURL, options: [:], completionHandler: nil)
    }

    var body: some View {
        let languages = TranslationLanguage.allCases
        let accent = Color(red: 0.16, green: 0.43, blue: 0.39)

        NavigationStack {
            ZStack {
                SettingsPaperBackground()

                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 22) {
                        VStack(alignment: .leading, spacing: 5) {
                            Text("Preferences")
                                .font(.system(size: 30, weight: .semibold))
                                .foregroundStyle(.primary)
                            Text("Language and transliteration changes apply to both the app and widget.")
                                .font(.system(size: 14, weight: .medium))
                                .foregroundStyle(.secondary)
                        }

                        VStack(alignment: .leading, spacing: 10) {
                            Text("Verse")
                                .font(.system(size: 12, weight: .bold))
                                .tracking(0.9)
                                .foregroundStyle(.secondary)

                            Toggle(isOn: $transliterationEnabled) {
                                Text("Show Transliteration")
                                    .font(.system(size: 16, weight: .semibold))
                                    .foregroundStyle(.primary)
                            }
                            .toggleStyle(SwitchToggleStyle(tint: accent))
                            .padding(.horizontal, 16)
                            .padding(.vertical, 14)
                            .settingsPanelStyle()
                        }

                        VStack(alignment: .leading, spacing: 10) {
                            Text("Notifications")
                                .font(.system(size: 12, weight: .bold))
                                .tracking(0.9)
                                .foregroundStyle(.secondary)

                            VStack(spacing: 0) {
                                Toggle(isOn: $dailyNotificationsEnabled) {
                                    VStack(alignment: .leading, spacing: 4) {
                                        Text("Daily Verse Alert")
                                            .font(.system(size: 16, weight: .semibold))
                                            .foregroundStyle(.primary)
                                        Text("Sent daily at 6:00 AM")
                                            .font(.system(size: 13, weight: .medium))
                                            .foregroundStyle(.secondary)
                                    }
                                }
                                .toggleStyle(SwitchToggleStyle(tint: accent))
                                .padding(.horizontal, 16)
                                .padding(.vertical, 14)
                            }
                            .settingsPanelStyle()
                        }

#if DEBUG
                        VStack(alignment: .leading, spacing: 10) {
                            Text("Debug")
                                .font(.system(size: 12, weight: .bold))
                                .tracking(0.9)
                                .foregroundStyle(.secondary)

                            Button {
                                Task {
                                    let scheduled = await VerseNotificationScheduler.scheduleDebugTestNotification(after: 10)
                                    await MainActor.run {
                                        debugNotificationMessage = scheduled
                                            ? "Scheduled. Lock your phone and wait about 10 seconds."
                                            : "Could not schedule. Check notification permission in iOS Settings."
                                        showingDebugNotificationAlert = true
                                    }
                                }
                            } label: {
                                Text("Send Test Notification (10s)")
                                    .font(.system(size: 16, weight: .semibold))
                                    .foregroundStyle(.primary)
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                    .padding(.horizontal, 16)
                                    .padding(.vertical, 14)
                                    .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                            .settingsPanelStyle()
                        }
#endif

                        VStack(alignment: .leading, spacing: 10) {
                            Text("Translation Language")
                                .font(.system(size: 12, weight: .bold))
                                .tracking(0.9)
                                .foregroundStyle(.secondary)

                            Picker("Translation Language", selection: $translationLanguageRaw) {
                                ForEach(languages) { language in
                                    Text(language.displayName).tag(language.rawValue)
                                }
                            }
                            .pickerStyle(.segmented)
                            .tint(accent)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 12)
                            .settingsPanelStyle()
                        }

                        VStack(alignment: .leading, spacing: 10) {
                            Text("App")
                                .font(.system(size: 12, weight: .bold))
                                .tracking(0.9)
                                .foregroundStyle(.secondary)

                            VStack(spacing: 0) {
                                SettingsRow(label: "Version", value: appVersion)

                                Rectangle()
                                    .fill(Color(uiColor: .separator).opacity(0.25))
                                    .frame(height: 1)
                                    .padding(.horizontal, 16)

                                Button {
                                    showingWidgetGuide = true
                                } label: {
                                    SettingsLinkRow(label: "Widget Setup Guide")
                                }
                                .buttonStyle(.plain)
                            }
                            .settingsPanelStyle()
                        }

                        VStack(alignment: .leading, spacing: 10) {
                            Text("Legal")
                                .font(.system(size: 12, weight: .bold))
                                .tracking(0.9)
                                .foregroundStyle(.secondary)

                            VStack(spacing: 0) {
                                Button {
                                    openPrivacyPolicy()
                                } label: {
                                    SettingsLinkRow(label: "Privacy Policy")
                                }
                                .buttonStyle(.plain)

                                Rectangle()
                                    .fill(Color(uiColor: .separator).opacity(0.25))
                                    .frame(height: 1)
                                    .padding(.horizontal, 16)

                                Button {
                                    openSupport()
                                } label: {
                                    SettingsLinkRow(label: "Support")
                                }
                                .buttonStyle(.plain)
                            }
                            .settingsPanelStyle()
                        }
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, 14)
                    .padding(.bottom, 28)
                }
            }
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.inline)
            .onChange(of: translationLanguageRaw) { _, _ in
                WidgetCenter.shared.reloadTimelines(ofKind: SharedAppConfig.widgetKind)
                Task {
                    await VerseNotificationScheduler.rescheduleIfNeededFromSettings()
                }
            }
            .onChange(of: transliterationEnabled) { _, _ in
                WidgetCenter.shared.reloadTimelines(ofKind: SharedAppConfig.widgetKind)
                Task {
                    await VerseNotificationScheduler.rescheduleIfNeededFromSettings()
                }
            }
            .onChange(of: dailyNotificationsEnabled) { oldValue, newValue in
                guard oldValue != newValue else { return }
                Task {
                    let applied = await VerseNotificationScheduler.setEnabled(newValue)
                    guard !applied else { return }
                    await MainActor.run {
                        dailyNotificationsEnabled = false
                        showingNotificationPermissionAlert = true
                    }
                }
            }
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") {
                        dismiss()
                    }
                }
            }
            .alert("Notifications Are Disabled", isPresented: $showingNotificationPermissionAlert) {
                Button("Not Now", role: .cancel) {}
                Button("Open Settings") {
                    guard let url = URL(string: UIApplication.openSettingsURLString) else { return }
                    openURL(url)
                }
            } message: {
                Text("Allow notifications in iOS Settings to receive daily verse alerts.")
            }
            .sheet(isPresented: $showingWidgetGuide) {
                WidgetSetupGuideView()
            }
            .alert("Privacy Policy URL Missing", isPresented: $showingPrivacyPolicyMissingAlert) {
                Button("OK", role: .cancel) {}
            } message: {
                Text("Set PrivacyPolicyURL in the app Info.plist/build settings to open it from Settings.")
            }
            .alert("Support URL Missing", isPresented: $showingSupportURLMissingAlert) {
                Button("OK", role: .cancel) {}
            } message: {
                Text("Set SupportURL in the app Info.plist/build settings to open it from Settings.")
            }
#if DEBUG
            .alert("Test Notification", isPresented: $showingDebugNotificationAlert) {
                Button("OK", role: .cancel) {}
            } message: {
                Text(debugNotificationMessage)
            }
#endif
        }
    }
}

private struct SettingsRow: View {
    let label: String
    let value: String

    var body: some View {
        HStack(spacing: 12) {
            Text(label)
                .font(.system(size: 16, weight: .medium))
                .foregroundStyle(.primary)
            Spacer()
            Text(value)
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(.secondary)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 14)
    }
}

private struct SettingsLinkRow: View {
    let label: String

    var body: some View {
        HStack(spacing: 12) {
            Text(label)
                .font(.system(size: 16, weight: .medium))
                .foregroundStyle(.primary)
            Spacer()
            Image(systemName: "chevron.right")
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(.tertiary)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 14)
        .contentShape(Rectangle())
    }
}

private struct SettingsPaperBackground: View {
    var body: some View {
        LinearGradient(
            colors: [
                Color(uiColor: .systemGroupedBackground),
                Color(uiColor: .secondarySystemGroupedBackground)
            ],
            startPoint: .top,
            endPoint: .bottom
        )
        .ignoresSafeArea()
    }
}

private extension View {
    func settingsPanelStyle() -> some View {
        self
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color(uiColor: .secondarySystemBackground), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .stroke(Color(uiColor: .separator).opacity(0.35), lineWidth: 1)
            )
    }
}

#if DEBUG
#Preview {
    SettingsView()
}
#endif
