// SPDX-License-Identifier: PolyForm-Noncommercial-1.0.0
// Copyright (C) 2026 Bain Gurley

//  The Watchlist as the user's own servers hold it (fork). Plex Discover serves each entry with
//  Plex's stock poster; a title the library owns shows the library's poster instead, the one the
//  server chose or the user set, so a tile looks the same here as in the library. The same match
//  answers the Watchlist page's In My Library filter. Also the page's sort and filter.

import Combine
import Foundation
import UIKit

@MainActor
final class WatchlistLibraryArt: ObservableObject {
    static let shared = WatchlistLibraryArt()

    /// Bumped whenever `owned` changes, so pages re-vend their tiles.
    @Published private(set) var version = 0

    /// Entry id to the owning server's item: the selected Plex server first, then the other
    /// servers in sidebar order.
    private(set) var owned: [String: MediaItem] = [:]

    /// Each server's matches, kept when a later ask of that server fails (offline), so posters
    /// don't fall back to Plex's while a server is briefly unreachable.
    private var byServer: [String: [String: MediaItem]] = [:]
    private var askedEntries: [PlexWatchlistItem] = []
    private var askedServers: [String] = []
    private var askedAt: Date?
    private var task: Task<Void, Never>?
    private var indexObserver: NSObjectProtocol?

    /// A server is asked again after this long, for titles added to the library since.
    private static let lifetime: TimeInterval = 600
    /// Titles per request: Plex takes the guids in the URL.
    private static let chunkSize = 40

    private init() {
        // The Plex library index landed or was rebuilt: titles older agents match only by
        // tmdb/imdb/tvdb can now be found.
        indexObserver = NotificationCenter.default.addObserver(
            forName: .libraryGUIDIndexDidUpdate, object: nil, queue: .main
        ) { [weak self] _ in
            MainActor.assumeIsolated {
                guard let self, !self.askedEntries.isEmpty else { return }
                self.refresh(self.askedEntries, force: true)
            }
        }
    }

    func owns(_ entry: PlexWatchlistItem) -> Bool {
        owned[entry.id] != nil
    }

    /// `entries` with the library's poster on each owned one; the rest keep Plex's.
    func displayed(_ entries: [PlexWatchlistItem]) -> [PlexWatchlistItem] {
        guard !owned.isEmpty else { return entries }
        return entries.map { entry in
            guard let poster = owned[entry.id].flatMap(PosterCell.posterURL(for:)) else { return entry }
            return entry.withPoster(poster)
        }
    }

    /// Asks the servers about `entries` unless the same list was asked of the same servers
    /// within `lifetime`. Cheap when nothing changed, so pages call it each time they draw.
    func refresh(_ entries: [PlexWatchlistItem], force: Bool = false) {
        let servers = Self.servers()
        let serverIDs = servers.map(\.id)
        if !force, entries.map(\.id) == askedEntries.map(\.id), serverIDs == askedServers,
           let askedAt, Date().timeIntervalSince(askedAt) < Self.lifetime {
            return
        }
        askedEntries = entries
        askedServers = serverIDs
        askedAt = Date()
        task?.cancel()
        guard !entries.isEmpty, !servers.isEmpty else {
            byServer = [:]
            publish([:])
            return
        }
        task = Task { [weak self] in
            let found = await Self.ask(servers, about: entries)
            guard !Task.isCancelled, let self else { return }
            var next: [String: [String: MediaItem]] = [:]
            for server in servers {
                // nil: this server failed; keep what it said before.
                if let items = found[server.id] ?? nil {
                    next[server.id] = Self.match(items, to: entries)
                } else if let previous = self.byServer[server.id] {
                    next[server.id] = previous
                }
            }
            // Titles on the selected Plex server that carry no plex:// guid (an older agent).
            if let plex = MediaProviderRegistry.shared.plexProvider as? PlexProvider, let ownedByPlex = found[plex.id] ?? nil {
                let matched = Self.match(ownedByPlex, to: entries)
                let missing = entries.filter { matched[$0.id] == nil }
                let indexed = await Self.indexed(missing, plex: plex)
                guard !Task.isCancelled else { return }
                next[plex.id, default: [:]].merge(indexed) { first, _ in first }
            }
            self.byServer = next
            var merged: [String: MediaItem] = [:]
            for server in servers {
                for (entryID, item) in next[server.id] ?? [:] where merged[entryID] == nil {
                    merged[entryID] = item
                }
            }
            self.publish(merged)
        }
    }

    private func publish(_ next: [String: MediaItem]) {
        let posters = { (map: [String: MediaItem]) in map.mapValues { PosterCell.posterURL(for: $0) } }
        guard Set(next.keys) != Set(owned.keys) || posters(next) != posters(owned) else { return }
        owned = next
        version += 1
    }

    /// The selected Plex server, then the others in sidebar order.
    private static func servers() -> [any MediaProvider] {
        let registry = MediaProviderRegistry.shared
        var seen = Set<String>()
        return ([registry.plexProvider].compactMap { $0 } + registry.secondaryProviders)
            .filter { seen.insert($0.id).inserted }
    }

    /// Each server's owned items for `entries`; nil for a server that failed.
    private static func ask(_ servers: [any MediaProvider],
                            about entries: [PlexWatchlistItem]) async -> [String: [MediaItem]?] {
        let titles = entries.map(TitleMatch.init)
        let chunks = stride(from: 0, to: titles.count, by: chunkSize).map {
            Array(titles[$0..<min($0 + chunkSize, titles.count)])
        }
        return await withTaskGroup(of: (String, [MediaItem]?).self) { group in
            for server in servers {
                group.addTask {
                    var found: [MediaItem] = []
                    for chunk in chunks {
                        guard let items = try? await server.ownedItems(matching: chunk, limit: chunk.count) else {
                            return (server.id, nil)
                        }
                        found += items
                    }
                    return (server.id, found)
                }
            }
            var out: [String: [MediaItem]?] = [:]
            for await (id, items) in group { out[id] = .some(items) }
            return out
        }
    }

    /// Which entry each item is: by the shared plex:// guid, else by a tmdb/imdb/tvdb id of the
    /// same kind (a movie and a show can share a TMDB number). The first item for an entry wins.
    static func match(_ items: [MediaItem], to entries: [PlexWatchlistItem]) -> [String: MediaItem] {
        var entryFor: [String: String] = [:]
        for entry in entries {
            if let plex = entry.plexGUID { entryFor["plex:\(plex)"] = entryFor["plex:\(plex)"] ?? entry.id }
            let title = TitleMatch(entry)
            for (source, value) in title.externalIDs {
                let key = "\(title.kind):\(source):\(value)"
                entryFor[key] = entryFor[key] ?? entry.id
            }
        }
        var out: [String: MediaItem] = [:]
        for item in items {
            let ids = item.externalIDs ?? [:]
            let hit = ids["plex"].flatMap { entryFor["plex:\($0)"] }
                ?? ids.sorted { $0.key < $1.key }.lazy.compactMap { entryFor["\(item.kind):\($0.key):\($0.value)"] }.first
            if let hit, out[hit] == nil { out[hit] = item }
        }
        return out
    }

    /// The selected Plex server's items for `entries` through its library index (tmdb/imdb/tvdb),
    /// the way the watchlist's More Info finds them.
    private static func indexed(_ entries: [PlexWatchlistItem], plex: PlexProvider) async -> [String: MediaItem] {
        var hits: [(entryID: String, entry: LibraryGUIDIndex.Entry)] = []
        for item in entries {
            if let tmdb = item.tmdbId,
               let hit = await LibraryGUIDIndex.shared.lookup(tmdbId: tmdb, type: item.type == .movie ? .movie : .tv) {
                hits.append((item.id, hit))
                continue
            }
            for guid in item.guids where !guid.hasPrefix("tmdb://") {
                if let hit = await LibraryGUIDIndex.shared.lookup(guid: guid) {
                    hits.append((item.id, hit))
                    break
                }
            }
        }
        guard !hits.isEmpty else { return [:] }
        let metadata = await LibraryGUIDIndex.items(for: hits.map(\.entry), serverURL: plex.serverURL,
                                                    authToken: plex.authToken)
        var out: [String: MediaItem] = [:]
        for hit in hits {
            guard let meta = metadata[hit.entry.ratingKey] else { continue }
            out[hit.entryID] = PlexMediaMapper.item(meta, providerID: plex.id, serverURL: plex.serverURL,
                                                    authToken: plex.authToken)
        }
        return out
    }
}

extension PlexWatchlistItem {
    /// This entry drawn with `poster`.
    func withPoster(_ poster: URL) -> PlexWatchlistItem {
        guard poster != posterURL else { return self }
        return PlexWatchlistItem(id: id, title: title, year: year, type: type, posterURL: poster,
                                 guids: guids, plexGUID: plexGUID)
    }
}

// MARK: - Sort and filter

/// The Watchlist page's filter: movies or shows, and whether a server holds the title.
struct WatchlistFilter: Equatable {
    enum Kind: String, CaseIterable {
        case all, movies, shows

        var title: String {
            switch self {
            case .all: String(localized: "All")
            case .movies: String(localized: "Movies")
            case .shows: String(localized: "TV Shows")
            }
        }
    }

    enum Availability: String, CaseIterable {
        case all, inLibrary, notInLibrary

        var title: String {
            switch self {
            case .all: String(localized: "All")
            case .inLibrary: String(localized: "In My Library")
            case .notInLibrary: String(localized: "Not in My Library")
            }
        }
    }

    var kind: Kind = .all
    var availability: Availability = .all

    private static let kindKey = "watchlistFilterKind"
    private static let availabilityKey = "watchlistFilterAvailability"

    static var saved: WatchlistFilter {
        let defaults = UserDefaults.standard
        return WatchlistFilter(
            kind: defaults.string(forKey: kindKey).flatMap { Kind(rawValue: $0) } ?? .all,
            availability: defaults.string(forKey: availabilityKey).flatMap { Availability(rawValue: $0) } ?? .all)
    }

    func save() {
        UserDefaults.standard.set(kind.rawValue, forKey: Self.kindKey)
        UserDefaults.standard.set(availability.rawValue, forKey: Self.availabilityKey)
    }

    /// The Filter button's label while a filter is on, e.g. "Movies · In My Library"; nil when none is.
    var summary: String? {
        var parts: [String] = []
        if kind != .all { parts.append(kind.title) }
        if availability != .all { parts.append(availability.title) }
        return parts.isEmpty ? nil : parts.joined(separator: " · ")
    }

    func admits(_ entry: PlexWatchlistItem, owned: Bool) -> Bool {
        switch kind {
        case .all: break
        case .movies: if entry.type != .movie { return false }
        case .shows: if entry.type != .show { return false }
        }
        switch availability {
        case .all: return true
        case .inLibrary: return owned
        case .notInLibrary: return !owned
        }
    }

    /// Two inline groups, Type and Availability, each one tap away; the active choice is checked.
    func menu(change: @escaping (WatchlistFilter) -> Void) -> UIMenu {
        let kinds = Kind.allCases.map { kind in
            UIAction(title: kind.title, state: kind == self.kind ? .on : .off) { _ in
                var next = self; next.kind = kind; change(next)
            }
        }
        let availabilities = Availability.allCases.map { availability in
            UIAction(title: availability.title, state: availability == self.availability ? .on : .off) { _ in
                var next = self; next.availability = availability; change(next)
            }
        }
        return UIMenu(children: [
            UIMenu(title: String(localized: "Type"), options: .displayInline, children: kinds),
            UIMenu(title: String(localized: "Availability"), options: .displayInline, children: availabilities)
        ])
    }
}

/// The Watchlist page's sort, named as the library's sorts are. "Recently Added" is the order
/// titles were added to the watchlist, which is the order Plex lists them in.
enum WatchlistSort {
    static let options: [LibrarySortOption] = [
        .addedAtDesc, .addedAtAsc, .titleAsc, .titleDesc, .releaseDateDesc, .releaseDateAsc
    ]

    private static let key = "watchlistSort"

    static var saved: LibrarySortOption {
        UserDefaults.standard.string(forKey: key).flatMap { LibrarySortOption(rawValue: $0) }
            .flatMap { options.contains($0) ? $0 : nil } ?? .addedAtDesc
    }

    static func save(_ option: LibrarySortOption) {
        UserDefaults.standard.set(option.rawValue, forKey: key)
    }

    static func menu(current: LibrarySortOption, select: @escaping (LibrarySortOption) -> Void) -> UIMenu {
        UIMenu(children: options.map { option in
            UIAction(title: option.displayName, state: option == current ? .on : .off) { _ in select(option) }
        })
    }

    /// `entries` (in Plex's order, newest first) filtered and sorted. Ties keep Plex's order.
    static func arranged(_ entries: [PlexWatchlistItem], by option: LibrarySortOption, filter: WatchlistFilter,
                         isOwned: (PlexWatchlistItem) -> Bool) -> [PlexWatchlistItem] {
        let kept = Array(entries.enumerated().filter { filter.admits($0.element, owned: isOwned($0.element)) })
        func byTitle(_ a: (offset: Int, element: PlexWatchlistItem), _ b: (offset: Int, element: PlexWatchlistItem),
                     ascending: Bool) -> Bool {
            let order = sortTitle(a.element.title).localizedStandardCompare(sortTitle(b.element.title))
            if order == .orderedSame { return a.offset < b.offset }
            return ascending ? order == .orderedAscending : order == .orderedDescending
        }
        let sorted: [(offset: Int, element: PlexWatchlistItem)]
        switch option {
        case .addedAtAsc:
            sorted = Array(kept.reversed())
        case .titleAsc:
            sorted = kept.sorted { byTitle($0, $1, ascending: true) }
        case .titleDesc:
            sorted = kept.sorted { byTitle($0, $1, ascending: false) }
        case .releaseDateDesc, .releaseDateAsc:
            let newestFirst = option == .releaseDateDesc
            sorted = kept.sorted { a, b in
                switch (a.element.year, b.element.year) {
                case let (x?, y?) where x != y: return newestFirst ? x > y : x < y
                case (nil, _?): return false   // no year: last either way
                case (_?, nil): return true
                default: return byTitle(a, b, ascending: true)
                }
            }
        default:
            sorted = kept
        }
        return sorted.map(\.element)
    }

    /// The title as a library sorts it: a leading "The", "A" or "An" set aside.
    static func sortTitle(_ title: String) -> String {
        for article in ["The ", "A ", "An "] where title.count > article.count
            && title.prefix(article.count).caseInsensitiveCompare(article) == .orderedSame {
            return String(title.dropFirst(article.count))
        }
        return title
    }
}
