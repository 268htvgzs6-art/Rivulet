// SPDX-License-Identifier: PolyForm-Noncommercial-1.0.0
// Copyright (C) 2025-2026 Bain Gurley

//
//  Audio and subtitle picks kept for their show or film only (`TitleTrackMemory`, fork).
//

import XCTest
@testable import Rivulet

final class TitleTrackMemoryTests: XCTestCase {
    private var suiteName: String!

    override func setUp() {
        super.setUp()
        suiteName = "TitleTrackMemoryTests.\(UUID().uuidString)"
        TrackIntentStore.defaults = UserDefaults(suiteName: suiteName)!
        TrackIntentStore.resetAll()
        TrackIntentStore.subtitleIntent = arabic
        TrackIntentStore.audioIntent = AudioIntent(language: "eng")
    }

    override func tearDown() {
        TrackIntentStore.defaults.removePersistentDomain(forName: suiteName)
        TrackIntentStore.defaults = .standard
        super.tearDown()
    }

    private let arabic = SubtitleIntent.foreignAudio(language: "ara", hearingImpaired: false)

    private func sub(_ id: Int, _ lang: String?) -> MediaTrack {
        MediaTrack(id: id, name: "Subtitle \(id)", languageCode: lang, codec: "srt")
    }

    private func audio(_ id: Int, _ lang: String?) -> MediaTrack {
        MediaTrack(id: id, name: "Audio \(id)", languageCode: lang, codec: "ac3", channels: 2)
    }

    /// What a title starts its subtitles on.
    private func starts(_ title: String, _ subs: [MediaTrack], audio: String = "jpn") -> Int? {
        TrackIntentResolver.resolveSubtitle(
            intent: TitleTrackMemory.subtitle(for: title, in: subs) ?? TrackIntentStore.effectiveSubtitleIntent,
            in: subs, audioLanguage: audio)?.id
    }

    func testSubtitlePickStaysWithItsShow() {
        let subs = [sub(1, "eng"), sub(2, "ara")]
        TitleTrackMemory.picked(subtitle: subs[0], in: subs, audioLanguage: "jpn", for: "plex:show")
        XCTAssertEqual(starts("plex:show", subs), 1)
        XCTAssertEqual(starts("plex:other", subs), 2)
        XCTAssertEqual(TrackIntentStore.subtitleIntent, arabic, "Settings is not touched")
    }

    func testAnEpisodeWithoutThePickGoesBySettings() {
        let subs = [sub(1, "eng"), sub(2, "ara")]
        TitleTrackMemory.picked(subtitle: subs[0], in: subs, audioLanguage: "jpn", for: "plex:show")
        XCTAssertEqual(starts("plex:show", [sub(5, "ara")]), 5)
    }

    func testOffStaysOffForItsShowOnly() {
        let subs = [sub(2, "ara")]
        TitleTrackMemory.picked(subtitle: nil, in: subs, audioLanguage: "jpn", for: "plex:show")
        XCTAssertNil(starts("plex:show", subs))
        XCTAssertEqual(starts("plex:other", subs), 2)
    }

    func testPickingWhatSettingsShowsClearsThePick() {
        let subs = [sub(1, "eng"), sub(2, "ara")]
        TitleTrackMemory.picked(subtitle: subs[0], in: subs, audioLanguage: "jpn", for: "plex:show")
        TitleTrackMemory.picked(subtitle: subs[1], in: subs, audioLanguage: "jpn", for: "plex:show")
        XCTAssertTrue(TitleTrackMemory.picks(for: "plex:show").isEmpty)
    }

    func testATrackWithoutALanguageIsNotRemembered() {
        let subs = [sub(1, nil), sub(2, "ara")]
        TitleTrackMemory.picked(subtitle: subs[0], in: subs, audioLanguage: "jpn", for: "plex:show")
        XCTAssertTrue(TitleTrackMemory.picks(for: "plex:show").isEmpty)
    }

    func testAudioPickStaysWithItsShow() {
        let tracks = [audio(1, "eng"), audio(2, "jpn")]
        TitleTrackMemory.picked(audio: tracks[1], in: tracks, for: "plex:show")
        XCTAssertEqual(TitleTrackMemory.audio(for: "plex:show", in: tracks)?.language, "jpn")
        XCTAssertNil(TitleTrackMemory.audio(for: "plex:other", in: tracks))
        XCTAssertNil(TitleTrackMemory.audio(for: "plex:show", in: [audio(1, "eng")]))
        XCTAssertEqual(TrackIntentStore.audioIntent, AudioIntent(language: "eng"), "Settings is not touched")
        TitleTrackMemory.picked(audio: tracks[0], in: tracks, for: "plex:show")
        XCTAssertTrue(TitleTrackMemory.picks(for: "plex:show").isEmpty)
    }

    /// With no audio language saved the server chooses, so even the English pick is kept.
    func testAudioPickIsKeptWhileTheServerChooses() {
        TrackIntentStore.audioIntent = nil
        let tracks = [audio(1, "eng"), audio(2, "jpn")]
        TitleTrackMemory.picked(audio: tracks[0], in: tracks, for: "plex:show")
        XCTAssertEqual(TitleTrackMemory.audio(for: "plex:show", in: tracks)?.language, "eng")
    }

    func testAudioAndSubtitlesAreKeptApart() {
        let subs = [sub(1, "eng"), sub(2, "ara")], tracks = [audio(1, "eng"), audio(2, "jpn")]
        TitleTrackMemory.picked(audio: tracks[1], in: tracks, for: "plex:show")
        TitleTrackMemory.picked(subtitle: subs[0], in: subs, audioLanguage: "jpn", for: "plex:show")
        TitleTrackMemory.picked(audio: tracks[0], in: tracks, for: "plex:show")
        XCTAssertEqual(starts("plex:show", subs), 1)
    }

    func testTheOldestPicksGoFirst() {
        for n in 0...TitleTrackMemory.limit { TitleTrackMemory.save(subtitle: .off, for: "plex:\(n)") }
        XCTAssertTrue(TitleTrackMemory.picks(for: "plex:0").isEmpty)
        XCTAssertFalse(TitleTrackMemory.picks(for: "plex:\(TitleTrackMemory.limit)").isEmpty)
    }
}
