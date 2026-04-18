//
//  ContentView.swift
//  GurbaniVerse
//
//  Created by Harsh Chinjer on 2025-12-20.
//

import SwiftUI
import UIKit
import LinkPresentation
import Photos

struct ContentView: View {
    @AppStorage(SharedAppConfig.translationLanguageKey, store: UserDefaults(suiteName: VerseStore.sharedSuiteName))
    private var translationLanguageRaw = TranslationLanguage.punjabi.rawValue
    @AppStorage(SharedAppConfig.transliterationEnabledKey, store: UserDefaults(suiteName: VerseStore.sharedSuiteName))
    private var transliterationEnabled = false
    @StateObject private var favoriteVerseStore = FavoriteVerseStore()
    @State private var showingSettings = false
    @State private var showingFavorites = false
    @State private var contentOpacity = 0.0
    @State private var favoriteToastMessage: String?
    @State private var favoriteToastDismissTask: Task<Void, Never>?

    private var translationLanguage: TranslationLanguage {
        TranslationLanguage(rawValue: translationLanguageRaw) ?? .punjabi
    }

    @State private var showingShareComposer = false

    private func handleFavoriteTap(for verse: Verse) {
        if favoriteVerseStore.isFavorite(verse) {
            showFavoriteToast("Already in favourites")
        } else {
            favoriteVerseStore.addFavorite(verse)
            showFavoriteToast("Added to favourites")
            AppReviewPrompter.recordPositiveActionAndSchedulePrompt()
        }
    }

    private func handleFavoriteRemoval(for verse: Verse) {
        favoriteVerseStore.removeFavorite(verse)
        showFavoriteToast("Removed from favourites")
    }

    private func showFavoriteToast(_ message: String) {
        favoriteToastDismissTask?.cancel()
        withAnimation(.easeInOut(duration: 0.2)) {
            favoriteToastMessage = message
        }
        favoriteToastDismissTask = Task { @MainActor in
            try? await Task.sleep(nanoseconds: 1_600_000_000)
            guard !Task.isCancelled else { return }
            withAnimation(.easeInOut(duration: 0.2)) {
                favoriteToastMessage = nil
            }
        }
    }

    var body: some View {
        let now = Date()
        let verse = VerseStore.verse(for: now)
        let verseDate = VerseDayRollover.startOfVerseDay(for: now)

        NavigationStack {
            ZStack {
                EditorialBackground()

                VStack(spacing: 0) {
                    HeaderStrip(translationLanguage: translationLanguage, verseDate: verseDate)
                        .padding(.horizontal, 20)
                        .padding(.top, 12)
                        .opacity(contentOpacity)

                    ScrollView(showsIndicators: false) {
                        VStack(alignment: .leading, spacing: 22) {
                            if let verse {
                                VersePanel(
                                    verse: verse,
                                    translationLanguage: translationLanguage,
                                    transliterationEnabled: transliterationEnabled,
                                    isFavorite: favoriteVerseStore.isFavorite(verse),
                                    onFavoriteTap: {
                                        handleFavoriteTap(for: verse)
                                    }
                                )
                            } else {
                                MissingDataPanel()
                            }
                        }
                        .padding(.horizontal, 20)
                        .padding(.top, 20)
                        .padding(.bottom, 28)
                        .opacity(contentOpacity)
                    }
                }
            }
            .navigationTitle("Gurbani Verse")
            .navigationBarTitleDisplayMode(.inline)
            .toolbarBackground(Color(uiColor: .systemBackground), for: .navigationBar)
            .toolbarBackground(.visible, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button {
                        showingSettings = true
                    } label: {
                        Image(systemName: "gearshape")
                            .font(.system(size: 16, weight: .semibold))
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Settings")
                }

                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showingFavorites = true
                    } label: {
                        Image(systemName: "heart.text.square")
                            .font(.system(size: 16, weight: .semibold))
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Favorite Verses")
                }

                ToolbarItem(placement: .topBarTrailing) {
                    if verse != nil {
                        Button {
                            showingShareComposer = true
                        } label: {
                            Image(systemName: "square.and.arrow.up")
                                .font(.system(size: 16, weight: .semibold))
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel("Share Verse")
                    }
                }
            }
            .sheet(isPresented: $showingShareComposer) {
                if let verse {
                    ShareComposerSheet(
                        verse: verse,
                        translationLanguage: translationLanguage,
                        transliterationEnabled: transliterationEnabled
                    )
                }
            }
            .sheet(isPresented: $showingFavorites) {
                FavoriteVersesView(
                    favoriteVerseStore: favoriteVerseStore,
                    translationLanguage: translationLanguage,
                    transliterationEnabled: transliterationEnabled,
                    onRemoveFavorite: handleFavoriteRemoval
                )
            }
            .sheet(isPresented: $showingSettings) {
                SettingsView()
            }
            .overlay(alignment: .top) {
                if let favoriteToastMessage {
                    FavoriteToastBanner(message: favoriteToastMessage)
                        .padding(.top, 8)
                        .padding(.horizontal, 16)
                        .transition(.move(edge: .top).combined(with: .opacity))
                }
            }
            .onAppear {
                AppReviewPrompter.recordAppSession()
                guard contentOpacity == 0 else { return }
                DispatchQueue.main.async {
                    withAnimation(.easeOut(duration: 0.35)) {
                        contentOpacity = 1
                    }
                }
            }
            .onDisappear {
                favoriteToastDismissTask?.cancel()
            }
        }
    }

}

private struct HeaderStrip: View {
    let translationLanguage: TranslationLanguage
    let verseDate: Date

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 12) {
            VStack(alignment: .leading, spacing: 4) {
                Text("Daily Verse")
                    .font(.system(size: 31, weight: .semibold))
                    .foregroundStyle(.primary)
                Text(verseDate.formatted(.dateTime.weekday(.wide).month(.abbreviated).day()))
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(.secondary)
                Text("From Shri Guru Granth Sahib Ji")
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(.secondary)
            }

            Spacer()

            Text(translationLanguage.displayName.uppercased())
                .font(.system(size: 10, weight: .bold))
                .tracking(0.8)
                .foregroundStyle(.primary)
                .padding(.horizontal, 9)
                .padding(.vertical, 6)
                .background(
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .fill(Color(uiColor: .tertiarySystemFill))
                )
        }
    }
}

private struct VersePanel: View {
    let verse: Verse
    let translationLanguage: TranslationLanguage
    let transliterationEnabled: Bool
    let isFavorite: Bool
    let onFavoriteTap: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            primaryVerseText

            Rectangle()
                .fill(Color(uiColor: .separator).opacity(0.5))
                .frame(height: 1)

            Text(verse.translation(for: translationLanguage))
                .font(.system(size: 19, weight: .regular))
                .foregroundStyle(.primary)
                .lineSpacing(3)
                .minimumScaleFactor(0.8)
                .fixedSize(horizontal: false, vertical: true)

            HStack(alignment: .center, spacing: 12) {
                if let sourceLine = verse.sourceLine(for: translationLanguage) {
                    Text(sourceLine)
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(.secondary)
                }

                Spacer()

                Button {
                    onFavoriteTap()
                } label: {
                    Image(systemName: isFavorite ? "heart.fill" : "heart")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(isFavorite ? Color.red : Color.secondary)
                        .frame(width: 16, height: 16)
                        .padding(8)
                        .background(
                            Circle()
                                .fill(Color(uiColor: .tertiarySystemFill))
                        )
                        .contentShape(Circle())
                        .accessibilityLabel(isFavorite ? "Already in Favorites" : "Save Favorite")
                }
                .buttonStyle(.borderless)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(20)
        .background(Color(uiColor: .secondarySystemBackground), in: RoundedRectangle(cornerRadius: 20, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .stroke(Color(uiColor: .separator).opacity(0.35), lineWidth: 1)
        )
    }

    @ViewBuilder
    private var primaryVerseText: some View {
        VStack(alignment: .leading, spacing: 8) {
            gurmukhiText
            if transliterationEnabled, let transliteration = verse.cleanedTransliteration {
                Text(transliteration)
                    .font(.system(size: 18, weight: .medium))
                    .foregroundStyle(.secondary)
                    .lineSpacing(2)
                    .minimumScaleFactor(0.8)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    private var gurmukhiText: some View {
        Text(verse.gurmukhi)
            .font(.system(size: 29, weight: .semibold))
            .foregroundStyle(.primary)
            .lineSpacing(3)
            .minimumScaleFactor(0.65)
            .fixedSize(horizontal: false, vertical: true)
    }
}

private struct FavoriteVersesView: View {
    @Environment(\.dismiss) private var dismiss
    @ObservedObject var favoriteVerseStore: FavoriteVerseStore
    let translationLanguage: TranslationLanguage
    let transliterationEnabled: Bool
    let onRemoveFavorite: (Verse) -> Void
    @State private var verseToShare: Verse?

    var body: some View {
        NavigationStack {
            ZStack {
                EditorialBackground()

                if favoriteVerseStore.favoriteVerses.isEmpty {
                    VStack(spacing: 12) {
                        Image(systemName: "heart.slash")
                            .font(.system(size: 30, weight: .semibold))
                            .foregroundStyle(.secondary)
                        Text("No Favorites Yet")
                            .font(.system(size: 20, weight: .semibold))
                            .foregroundStyle(.primary)
                        Text("Tap the heart on a verse to save it here.")
                            .font(.system(size: 14, weight: .medium))
                            .foregroundStyle(.secondary)
                    }
                    .multilineTextAlignment(.center)
                    .padding(24)
                } else {
                    List {
                        ForEach(favoriteVerseStore.favoriteVerses, id: \.id) { verse in
                            FavoriteVerseRow(
                                verse: verse,
                                translationLanguage: translationLanguage,
                                transliterationEnabled: transliterationEnabled,
                                onShare: {
                                    verseToShare = verse
                                }
                            )
                            .listRowInsets(EdgeInsets(top: 10, leading: 16, bottom: 10, trailing: 16))
                            .listRowBackground(Color.clear)
                            .swipeActions(edge: .trailing, allowsFullSwipe: true) {
                                Button(role: .destructive) {
                                    onRemoveFavorite(verse)
                                } label: {
                                    Label("Remove", systemImage: "trash")
                                }
                            }
                        }
                    }
                    .listStyle(.plain)
                    .scrollContentBackground(.hidden)
                    .background(Color.clear)
                }
            }
            .navigationTitle("Favorite Verses")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") {
                        dismiss()
                    }
                }
            }
            .sheet(isPresented: Binding(
                get: { verseToShare != nil },
                set: { isPresented in
                    if !isPresented {
                        verseToShare = nil
                    }
                }
            )) {
                if let verseToShare {
                    ShareComposerSheet(
                        verse: verseToShare,
                        translationLanguage: translationLanguage,
                        transliterationEnabled: transliterationEnabled
                    )
                }
            }
        }
    }
}

private struct FavoriteVerseRow: View {
    let verse: Verse
    let translationLanguage: TranslationLanguage
    let transliterationEnabled: Bool
    let onShare: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(verse.gurmukhi)
                .font(.system(size: 22, weight: .semibold))
                .foregroundStyle(.primary)
                .lineSpacing(2)
                .lineLimit(2)

            if transliterationEnabled, let transliteration = verse.cleanedTransliteration {
                Text(transliteration)
                    .font(.system(size: 15, weight: .medium))
                    .foregroundStyle(.secondary)
                    .lineLimit(2)
            }

            Text(verse.translation(for: translationLanguage))
                .font(.system(size: 15, weight: .regular))
                .foregroundStyle(.primary)
                .lineSpacing(2)
                .lineLimit(3)

            if let sourceLine = verse.sourceLine(for: translationLanguage) {
                Text(sourceLine)
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(.secondary)
            }
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(Color(uiColor: .secondarySystemBackground))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .stroke(Color(uiColor: .separator).opacity(0.35), lineWidth: 1)
        )
        .contextMenu {
            Button(action: onShare) {
                Label("Share", systemImage: "square.and.arrow.up")
            }
        }
    }
}

private struct FavoriteToastBanner: View {
    let message: String

    var body: some View {
        Text(message)
            .font(.system(size: 14, weight: .semibold))
            .foregroundStyle(.primary)
            .padding(.horizontal, 14)
            .padding(.vertical, 10)
            .background(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(Color(uiColor: .secondarySystemBackground))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .stroke(Color(uiColor: .separator).opacity(0.35), lineWidth: 1)
            )
            .shadow(color: Color.black.opacity(0.08), radius: 8, y: 3)
    }
}

private struct MissingDataPanel: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Private verse dataset omitted")
                .font(.system(size: 19, weight: .semibold))
                .foregroundStyle(.orange)
            Text("This public repository does not include the private contents of GurbaniVerseDaily.json.")
                .font(.system(size: 15, weight: .regular))
                .foregroundStyle(.secondary)
        }
        .padding(20)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.orange.opacity(0.12), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .stroke(Color.orange.opacity(0.35), lineWidth: 1)
        )
    }
}

private struct EditorialBackground: View {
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

private enum ShareCardTheme: String, CaseIterable, Identifiable {
    case kesriChitta
    case neelaKhalsa
    case lightClassic
    case darkClassic

    var id: String { rawValue }

    var optionTitle: String {
        switch self {
        case .kesriChitta:
            return "Kesri Chitta"
        case .neelaKhalsa:
            return "Neela Khalsa"
        case .lightClassic:
            return "Light"
        case .darkClassic:
            return "Dark"
        }
    }

    var backgroundColors: [Color] {
        switch self {
        case .kesriChitta:
            return [
                Color(red: 0.95, green: 0.57, blue: 0.19),
                Color(red: 0.99, green: 0.96, blue: 0.90)
            ]
        case .neelaKhalsa:
            return [
                Color(red: 0.05, green: 0.16, blue: 0.43),
                Color(red: 0.11, green: 0.30, blue: 0.67)
            ]
        case .lightClassic:
            return [
                Color(red: 0.97, green: 0.97, blue: 0.95),
                Color(red: 0.89, green: 0.90, blue: 0.92)
            ]
        case .darkClassic:
            return [
                Color(red: 0.03, green: 0.03, blue: 0.04),
                Color(red: 0.12, green: 0.12, blue: 0.14)
            ]
        }
    }

    var panelFill: Color {
        switch self {
        case .kesriChitta, .lightClassic:
            return Color.white.opacity(0.82)
        case .neelaKhalsa:
            return Color.white.opacity(0.11)
        case .darkClassic:
            return Color.white.opacity(0.07)
        }
    }

    var panelStroke: Color {
        switch self {
        case .kesriChitta, .lightClassic:
            return Color.black.opacity(0.10)
        case .neelaKhalsa:
            return Color.white.opacity(0.20)
        case .darkClassic:
            return Color.white.opacity(0.14)
        }
    }

    var primaryText: Color {
        switch self {
        case .kesriChitta, .lightClassic:
            return Color.black.opacity(0.90)
        case .neelaKhalsa:
            return Color.white.opacity(0.94)
        case .darkClassic:
            return Color.white.opacity(0.96)
        }
    }

    var secondaryText: Color {
        switch self {
        case .kesriChitta, .lightClassic:
            return Color.black.opacity(0.65)
        case .neelaKhalsa:
            return Color.white.opacity(0.75)
        case .darkClassic:
            return Color.white.opacity(0.70)
        }
    }

    var watermarkFill: Color {
        switch self {
        case .kesriChitta, .lightClassic:
            return Color.white.opacity(0.70)
        case .neelaKhalsa:
            return Color.white.opacity(0.18)
        case .darkClassic:
            return Color.white.opacity(0.12)
        }
    }
}

private struct ShareComposerSheet: View {
    @Environment(\.dismiss) private var dismiss

    let verse: Verse
    let translationLanguage: TranslationLanguage
    let transliterationEnabled: Bool

    @State private var selectedTheme: ShareCardTheme = .kesriChitta
    @State private var renderedCards: [ShareCardTheme: UIImage] = [:]
    @State private var sharePayload: SharePayload?
    @State private var photoSaveAlert: PhotoSaveAlert?
    @State private var isSavingToPhotos = false

    var body: some View {
        NavigationStack {
            GeometryReader { proxy in
                let maxCardWidthByWidth = min(max(proxy.size.width - 32, 0), 420)
                let availableHeightForCard = max(380, proxy.size.height - 215)
                let maxCardWidthByHeight = availableHeightForCard * (1080.0 / 1920.0)
                let rawCardWidth = min(maxCardWidthByWidth, maxCardWidthByHeight)
                let cardWidth = max(1, rawCardWidth.isFinite ? rawCardWidth : 1)
                let rawCardHeight = cardWidth * (1920.0 / 1080.0)
                let cardHeight = max(1, rawCardHeight.isFinite ? rawCardHeight : 1)

                VStack(spacing: 14) {
                    TabView(selection: $selectedTheme) {
                        ForEach(ShareCardTheme.allCases) { theme in
                            Group {
                                if let rendered = renderedCards[theme] {
                                    Image(uiImage: rendered)
                                        .resizable()
                                        .scaledToFill()
                                } else {
                                    RoundedRectangle(cornerRadius: 22, style: .continuous)
                                        .fill(Color(uiColor: .secondarySystemBackground))
                                        .overlay {
                                            ProgressView()
                                        }
                                }
                            }
                            .frame(width: cardWidth, height: cardHeight)
                            .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
                            .overlay(
                                RoundedRectangle(cornerRadius: 22, style: .continuous)
                                    .stroke(Color.primary.opacity(0.12), lineWidth: 1)
                            )
                            .shadow(color: Color.black.opacity(0.14), radius: 14, y: 7)
                            .tag(theme)
                            .padding(.vertical, 8)
                        }
                    }
                    .tabViewStyle(.page(indexDisplayMode: .never))
                    .frame(height: cardHeight + 36)

                    HStack(spacing: 8) {
                        ForEach(ShareCardTheme.allCases) { theme in
                            Capsule(style: .continuous)
                                .fill(theme == selectedTheme ? Color.primary.opacity(0.8) : Color.secondary.opacity(0.35))
                                .frame(width: theme == selectedTheme ? 18 : 6, height: 6)
                        }
                    }
                    .padding(.top, 2)

                    Text(selectedTheme.optionTitle)
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(.secondary)
                        .padding(.top, 10)

                    HStack(spacing: 12) {
                        Button {
                            shareSelectedTheme()
                        } label: {
                            Label("Share", systemImage: "square.and.arrow.up")
                                .font(.system(size: 16, weight: .semibold))
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 12)
                        }
                        .buttonStyle(.borderedProminent)
                        .tint(Color(red: 0.16, green: 0.43, blue: 0.39))

                        Button {
                            saveSelectedThemeToPhotos()
                        } label: {
                            Label(
                                isSavingToPhotos ? "Saving..." : "Save",
                                systemImage: "arrow.down.to.line"
                            )
                            .font(.system(size: 16, weight: .semibold))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 12)
                        }
                        .buttonStyle(.bordered)
                        .disabled(isSavingToPhotos)
                    }
                    .padding(.horizontal, 20)
                    .padding(.bottom, 10)
                }
            }
            .navigationTitle("Share Verse")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") {
                        dismiss()
                    }
                }
            }
        }
        .task {
            renderAllCards()
        }
        .sheet(item: $sharePayload) { payload in
            ActivityView(
                activityItems: [
                    ShareImageActivityItemSource(image: payload.image, title: payload.title)
                ],
                onComplete: { completed in
                    guard completed else { return }
                    AppReviewPrompter.recordPositiveActionAndSchedulePrompt()
                }
            )
        }
        .alert(item: $photoSaveAlert) { alert in
            Alert(
                title: Text(alert.title),
                message: Text(alert.message),
                dismissButton: .default(Text("OK"))
            )
        }
    }

    private func shareSelectedTheme() {
        let image = resolvedCardImage(for: selectedTheme)
        guard let image else {
            return
        }
        sharePayload = SharePayload(image: image, title: "Gurbani Verse")
    }

    private func saveSelectedThemeToPhotos() {
        guard let image = resolvedCardImage(for: selectedTheme) else {
            return
        }

        isSavingToPhotos = true

        Task { @MainActor in
            defer { isSavingToPhotos = false }

            let authorizationStatus = await requestAddOnlyPhotoLibraryAccess()
            switch authorizationStatus {
            case .authorized, .limited:
                do {
                    try await saveImageToPhotoLibrary(image)
                    photoSaveAlert = PhotoSaveAlert(
                        title: "Saved to Photos",
                        message: "Your verse card is now in your gallery."
                    )
                    AppReviewPrompter.recordPositiveActionAndSchedulePrompt()
                } catch {
                    photoSaveAlert = PhotoSaveAlert(
                        title: "Couldn't Save",
                        message: "Please try again."
                    )
                }
            case .denied, .restricted:
                photoSaveAlert = PhotoSaveAlert(
                    title: "Photos Access Needed",
                    message: "Allow photo access in Settings to save verse cards."
                )
            case .notDetermined:
                photoSaveAlert = PhotoSaveAlert(
                    title: "Couldn't Save",
                    message: "Please try again."
                )
            @unknown default:
                photoSaveAlert = PhotoSaveAlert(
                    title: "Couldn't Save",
                    message: "An unknown error occurred."
                )
            }
        }
    }

    private func renderAllCards() {
        for theme in ShareCardTheme.allCases where renderedCards[theme] == nil {
            if let image = shareCardImage(for: theme) {
                renderedCards[theme] = image
            }
        }
    }

    private func resolvedCardImage(for theme: ShareCardTheme) -> UIImage? {
        if let existingImage = renderedCards[theme] {
            return existingImage
        }

        guard let generatedImage = shareCardImage(for: theme) else {
            return nil
        }

        renderedCards[theme] = generatedImage
        return generatedImage
    }

    private func requestAddOnlyPhotoLibraryAccess() async -> PHAuthorizationStatus {
        await withCheckedContinuation { continuation in
            PHPhotoLibrary.requestAuthorization(for: .addOnly) { status in
                continuation.resume(returning: status)
            }
        }
    }

    private func saveImageToPhotoLibrary(_ image: UIImage) async throws {
        try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Void, Error>) in
            PHPhotoLibrary.shared().performChanges({
                PHAssetChangeRequest.creationRequestForAsset(from: image)
            }) { success, error in
                if let error {
                    continuation.resume(throwing: error)
                } else if success {
                    continuation.resume(returning: ())
                } else {
                    continuation.resume(throwing: PhotoSaveError.unknown)
                }
            }
        }
    }

    private func shareCardImage(for theme: ShareCardTheme) -> UIImage? {
        let card = VerseShareCard(
            verse: verse,
            translationLanguage: translationLanguage,
            transliterationEnabled: transliterationEnabled,
            theme: theme
        )
        .frame(width: 1080, height: 1920)

        let renderer = ImageRenderer(content: card)
        renderer.scale = 1
        return renderer.uiImage
    }
}

private struct SharePayload: Identifiable {
    let id = UUID()
    let image: UIImage
    let title: String
}

private struct PhotoSaveAlert: Identifiable {
    let id = UUID()
    let title: String
    let message: String
}

private enum PhotoSaveError: Error {
    case unknown
}

private final class ShareImageActivityItemSource: NSObject, UIActivityItemSource {
    private let image: UIImage
    private let title: String

    init(image: UIImage, title: String) {
        self.image = image
        self.title = title
    }

    func activityViewControllerPlaceholderItem(_ activityViewController: UIActivityViewController) -> Any {
        image
    }

    func activityViewController(
        _ activityViewController: UIActivityViewController,
        itemForActivityType activityType: UIActivity.ActivityType?
    ) -> Any? {
        image
    }

    func activityViewControllerLinkMetadata(_ activityViewController: UIActivityViewController) -> LPLinkMetadata? {
        let metadata = LPLinkMetadata()
        metadata.title = title
        let provider = NSItemProvider(object: image)
        metadata.imageProvider = provider
        metadata.iconProvider = provider
        return metadata
    }
}

private struct VerseShareCard: View {
    let verse: Verse
    let translationLanguage: TranslationLanguage
    let transliterationEnabled: Bool
    let theme: ShareCardTheme

    var body: some View {
        ZStack {
            LinearGradient(
                colors: theme.backgroundColors,
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )

            RoundedRectangle(cornerRadius: 60, style: .continuous)
                .fill(theme.panelFill)
                .padding(60)
                .overlay(
                    RoundedRectangle(cornerRadius: 60, style: .continuous)
                        .stroke(theme.panelStroke, lineWidth: 2)
                        .padding(60)
                )

            VStack(spacing: 0) {
                Spacer(minLength: 0)

                VStack(spacing: 26) {
                    Text("Gurbani Verse")
                        .font(.system(size: 56, weight: .bold))
                        .foregroundStyle(theme.secondaryText)

                    Text(verse.gurmukhi)
                        .font(.system(size: 76, weight: .semibold))
                        .multilineTextAlignment(.center)
                        .lineSpacing(8)
                        .foregroundStyle(theme.primaryText)
                        .minimumScaleFactor(0.52)
                        .lineLimit(5)

                    if transliterationEnabled, let transliteration = verse.cleanedTransliteration {
                        Text(transliteration)
                            .font(.system(size: 50, weight: .medium))
                            .multilineTextAlignment(.center)
                            .lineSpacing(7)
                            .foregroundStyle(theme.secondaryText)
                            .minimumScaleFactor(0.58)
                            .lineLimit(4)
                    }

                    Text(verse.translation(for: translationLanguage))
                        .font(.system(size: 50, weight: .medium))
                        .multilineTextAlignment(.center)
                        .lineSpacing(7)
                        .foregroundStyle(theme.primaryText)
                        .minimumScaleFactor(0.58)
                        .lineLimit(5)

                    if let source = verse.sourceLine(for: translationLanguage) {
                        Text(source)
                            .font(.system(size: 34, weight: .semibold))
                            .foregroundStyle(theme.secondaryText)
                    }
                }
                .frame(maxWidth: .infinity)

                Spacer(minLength: 0)

                HStack(spacing: 12) {
                    Image("ShareWatermarkIcon")
                        .resizable()
                        .scaledToFill()
                        .frame(width: 46, height: 46)
                        .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: 10, style: .continuous)
                                .stroke(theme.panelStroke, lineWidth: 1)
                        )

                    Text("Gurbani Verse")
                        .font(.system(size: 32, weight: .semibold))
                        .foregroundStyle(theme.secondaryText)
                }
                .padding(.horizontal, 22)
                .padding(.vertical, 10)
                .background(theme.watermarkFill, in: Capsule())
            }
            .padding(.horizontal, 92)
            .padding(.vertical, 78)
        }
    }
}

private struct ActivityView: UIViewControllerRepresentable {
    let activityItems: [Any]
    let onComplete: (@MainActor (Bool) -> Void)?

    func makeUIViewController(context: Context) -> UIActivityViewController {
        let controller = UIActivityViewController(activityItems: activityItems, applicationActivities: nil)
        controller.completionWithItemsHandler = { _, completed, _, _ in
            guard let onComplete else { return }
            Task { @MainActor in
                onComplete(completed)
            }
        }
        return controller
    }

    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {}
}

#if DEBUG
#Preview {
    ContentView()
}
#endif
