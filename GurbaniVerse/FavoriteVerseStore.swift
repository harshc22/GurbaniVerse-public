//
//  FavoriteVerseStore.swift
//  GurbaniVerse
//
//  Persists and exposes the user's favorite verses.
//

import Foundation
import Combine

@MainActor
final class FavoriteVerseStore: ObservableObject {
    @Published private(set) var favoriteVerseIDs: [Int] = []

    private let defaults: UserDefaults
    private let storageKey: String

    init(
        defaults: UserDefaults? = nil,
        storageKey: String? = nil
    ) {
        self.defaults = defaults ?? (UserDefaults(suiteName: VerseStore.sharedSuiteName) ?? .standard)
        self.storageKey = storageKey ?? SharedAppConfig.favoriteVerseIDsKey
        load()
#if DEBUG
        seedDebugFavoritesIfNeeded()
#endif
    }

    var favoriteVerses: [Verse] {
        favoriteVerseIDs.compactMap(VerseStore.verse(withID:))
    }

    func isFavorite(_ verse: Verse) -> Bool {
        favoriteVerseIDs.contains(verse.id)
    }

    func addFavorite(_ verse: Verse) {
        guard !isFavorite(verse) else { return }
        favoriteVerseIDs.insert(verse.id, at: 0)
        persist()
    }

    func removeFavorite(_ verse: Verse) {
        let previousCount = favoriteVerseIDs.count
        favoriteVerseIDs.removeAll { $0 == verse.id }
        guard favoriteVerseIDs.count != previousCount else { return }
        persist()
    }

    private func load() {
        let storedIDs = defaults.array(forKey: storageKey) as? [Int] ?? []
        var seen: Set<Int> = []
        let cleaned = storedIDs
            .filter { seen.insert($0).inserted }
            .filter { VerseStore.verse(withID: $0) != nil }

        favoriteVerseIDs = cleaned
        if cleaned != storedIDs {
            persist()
        }
    }

    private func persist() {
        defaults.set(favoriteVerseIDs, forKey: storageKey)
    }

#if DEBUG
    private func seedDebugFavoritesIfNeeded() {
        guard favoriteVerseIDs.isEmpty else { return }
        let seededIDs = VerseStore.loadVerses().prefix(4).map(\.id)
        guard !seededIDs.isEmpty else { return }
        favoriteVerseIDs = seededIDs
        persist()
    }
#endif
}
