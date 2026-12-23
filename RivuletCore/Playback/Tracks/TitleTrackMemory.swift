// SPDX-License-Identifier: PolyForm-Noncommercial-1.0.0
// Copyright (C) 2025-2026 Bain Gurley

//
//  The audio and subtitles picked in the player, kept for that show or film only (fork).
//  Settings (`TrackIntentStore`) decides for every title without a pick of its own.
//  Per Plex Home profile, on this device only.
//

import Foundation

enum TitleTrackMemory {
    struct Picks: Codable, Equatable {
        var audio: AudioIntent?
        var subtitle: SubtitleIntent?
        var savedAt = Date()

        var isEmpty: Bool { audio == nil && subtitle == nil }
    }

    /// The shows and films remembered; past this, the ones picked longest ago go.
    static let limit = 400

    private static var storageKey: String {
        let base = "titleTrackPicks"
        guard let user = TrackIntentStore.defaults.object(forKey: PlexProfileSession.savedUserIDKey) as? Int else { return base }
        return "\(base)_user_\(user)"
    }

    private static var all: [String: Picks] {
        get {
            TrackIntentStore.defaults.data(forKey: storageKey)
                .flatMap { try? JSONDecoder().decode([String: Picks].self, from: $0) } ?? [:]
        }
        set {
            var kept = newValue
            if kept.count > limit {
                kept = Dictionary(uniqueKeysWithValues: kept.sorted { $0.value.savedAt > $1.value.savedAt }.prefix(limit)
                    .map { ($0.key, $0.value) })
            }
            if let data = try? JSONEncoder().encode(kept) { TrackIntentStore.defaults.set(data, forKey: storageKey) }
        }
    }

    // MARK: Picks

    static func picks(for title: String?) -> Picks {
        title.flatMap { all[$0] } ?? Picks()
    }

    /// nil forgets the audio pick, so Settings decides again.
    static func save(audio: AudioIntent?, for title: String?) {
        update(title) { $0.audio = audio }
    }

    /// nil forgets the subtitle pick; `.off` is a pick of its own.
    static func save(subtitle: SubtitleIntent?, for title: String?) {
        update(title) { $0.subtitle = subtitle }
    }

    private static func update(_ title: String?, _ change: (inout Picks) -> Void) {
        guard let title else { return }
        var map = all
        var picks = map[title] ?? Picks()
        let before = picks
        change(&picks)
        guard picks != before else { return }
        picks.savedAt = Date()
        map[title] = picks.isEmpty ? nil : picks
        all = map
    }

    // MARK: Resolving

    /// The audio picked for this title, when one of `tracks` is in its language.
    static func audio(for title: String?, in tracks: [MediaTrack]) -> AudioIntent? {
        guard let pick = picks(for: title).audio,
              tracks.contains(where: { TrackLanguage.matches($0.languageCode ?? $0.language, pick.language) }) else { return nil }
        return pick
    }

    /// The subtitles picked for this title: Off, or a track `tracks` can answer. An episode without
    /// it goes by Settings.
    static func subtitle(for title: String?, in tracks: [MediaTrack]) -> SubtitleIntent? {
        guard let pick = picks(for: title).subtitle else { return nil }
        if case .off = pick { return pick }
        return TrackIntentResolver.resolveSubtitle(intent: pick, in: tracks) == nil ? nil : pick
    }

    // MARK: Picking

    /// Audio picked in the player. The track Settings would play anyway clears the title's pick, but
    /// only with an audio language saved: without one the server chooses, and may choose differently next time.
    static func picked(audio track: MediaTrack, in tracks: [MediaTrack], for title: String?) {
        let settings = TrackIntentStore.audioIntent.flatMap { TrackIntentResolver.resolveAudio(intent: $0, in: tracks) }
        guard settings?.id != track.id else { return save(audio: nil, for: title) }
        guard TrackLanguage.isKnown(track.languageCode ?? track.language) else { return }
        save(audio: AudioIntent(from: track), for: title)
    }

    /// Subtitles picked in the player; nil is Off. What Settings would show anyway clears the title's
    /// pick. A track without a language can't be found again, so it leaves the memory alone.
    static func picked(subtitle track: MediaTrack?, in tracks: [MediaTrack], audioLanguage: String?, for title: String?) {
        let settings = TrackIntentResolver.resolveSubtitle(intent: TrackIntentStore.effectiveSubtitleIntent, in: tracks,
                                                           audioLanguage: audioLanguage)
        guard settings?.id != track?.id else { return save(subtitle: nil, for: title) }
        guard let track else { return save(subtitle: .off, for: title) }
        guard TrackLanguage.isKnown(track.languageCode ?? track.language) else { return }
        save(subtitle: SubtitleIntent(from: track), for: title)
    }
}
