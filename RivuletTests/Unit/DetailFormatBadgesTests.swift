// SPDX-License-Identifier: PolyForm-Noncommercial-1.0.0
// Copyright (C) 2025-2026 Bain Gurley

//
//  DetailFormatBadgesTests.swift
//  RivuletTests
//

import XCTest
@testable import Rivulet

/// The detail pages' format badges (fork): logos, the source from the file name, IMAX, no 3D, and the order.
final class DetailFormatBadgesTests: XCTestCase {
    private func audio(_ codec: String, profile: String?, layout: String) -> AudioTrack {
        AudioTrack(
            id: "a1", index: 0, codec: codec, profile: profile, channels: 8, channelLayout: layout,
            language: "en", title: nil, extendedTitle: nil,
            bitrate: nil, samplingRate: 48_000, isDefault: true, isForced: false, isSelected: true
        )
    }

    private func source(range: VideoTrack.VideoRange = .sdr, hdr10Plus: Bool = false, height: Int = 2160,
                        fileName: String?, is3D: Bool = false, audio: [AudioTrack] = [],
                        subtitles: [SubtitleTrack] = []) -> MediaSource {
        let video = VideoTrack(
            id: "v1", codec: "hevc", profile: "Main 10", level: nil,
            width: nil, height: height, frameRate: 24, bitrate: nil,
            videoRange: range, isDefault: true, scanType: "progressive", hasHDR10Plus: hdr10Plus
        )
        return MediaSource(
            id: "1", container: "mkv", duration: 7200, bitrate: nil, fileSize: nil,
            fileName: fileName, videoResolution: height >= 2160 ? "4k" : "1080", is3D: is3D,
            videoTracks: [video], audioTracks: audio, subtitleTracks: subtitles,
            streamKind: .directPlay, streamURL: nil
        )
    }

    func test_uhdRemux_dolbyVisionAtmos_inOrder() {
        let file = "/volume1/Movies/Dune (2021)/Dune.2021.2160p.UHD.BluRay.REMUX.DV.HDR.TrueHD.Atmos.7.1-FGT.mkv"
        let badges = DetailFormatBadges.badges(
            for: source(range: .dolbyVision(profile: 7), fileName: file,
                        audio: [audio("truehd", profile: "atmos", layout: "7.1")]),
            edition: nil)
        XCTAssertEqual(badges, [.filled("4K"), .dolby("VISION"), .outlined("UHD Blu-ray"), .outlined("REMUX"),
                                .dolby("ATMOS")])
    }

    /// The server's HDR10 becomes HDR10+ when the name says so; an SDR file never turns HDR from its name.
    func test_hdr10Plus_fromNameOnlyOnTopOfHDR10() {
        let file = "Movie.2020.2160p.WEB-DL.HDR10+.mkv"
        XCTAssertEqual(DetailFormatBadges.badges(for: source(range: .hdr10, fileName: file), edition: nil),
                       [.filled("4K"), .mark("HDR10+"), .outlined("WEB-DL")])
        XCTAssertEqual(DetailFormatBadges.badges(for: source(range: .hdr10, fileName: "Movie.2020.2160p.WEB-DL.mkv"),
                                                 edition: nil),
                       [.filled("4K"), .mark("HDR10"), .outlined("WEB-DL")])
        XCTAssertEqual(DetailFormatBadges.badges(for: source(range: .sdr, fileName: file), edition: nil),
                       [.filled("4K"), .outlined("WEB-DL")])
    }

    func test_hlgAndDTSX_areMarks_plainCodecsAndChannelsAreNot() {
        let dtsX = audio("dts", profile: "ma + dts:x", layout: "7.1")
        XCTAssertEqual(DetailFormatBadges.badges(for: source(range: .hlg, fileName: nil, audio: [dtsX]), edition: nil),
                       [.filled("4K"), .mark("HLG"), .mark("dts:X")])
        let eac3 = audio("eac3", profile: nil, layout: "5.1")
        XCTAssertEqual(DetailFormatBadges.badges(for: source(height: 1080, fileName: nil, audio: [eac3]), edition: nil),
                       [.filled("HD")])
    }

    /// IMAX comes from the name only when there is no edition; the edition itself is in the year and runtime text.
    func test_imax_onlyWithoutEdition() {
        let file = "/Movies/Oppenheimer (2023)/Oppenheimer.2023.IMAX.1080p.BluRay.x264.mkv"
        XCTAssertEqual(DetailFormatBadges.badges(for: source(height: 1080, fileName: file), edition: nil),
                       [.filled("HD"), .outlined("Blu-ray"), .outlined("IMAX")])
        XCTAssertEqual(DetailFormatBadges.badges(for: source(height: 1080, fileName: file), edition: "IMAX Edition"),
                       [.filled("HD"), .outlined("Blu-ray")])
        XCTAssertEqual(DetailFormatBadges.badges(for: source(height: 1080, fileName: file), edition: "  "),
                       [.filled("HD"), .outlined("Blu-ray"), .outlined("IMAX")])
    }

    /// No 3D badge, even when the server marks the file 3D.
    func test_3D_isNotShown() {
        XCTAssertEqual(DetailFormatBadges.badges(for: source(height: 1080, fileName: "Avatar.2009.1080p.BluRay.3D.mkv",
                                                             is3D: true), edition: nil),
                       [.filled("HD"), .outlined("Blu-ray")])
    }

    func test_accessibilityLast() {
        func sub(_ codec: String, sdh: Bool) -> SubtitleTrack {
            SubtitleTrack(id: codec, index: 0, codec: codec, language: "en", title: nil, extendedTitle: nil,
                          isDefault: false, isForced: false, isHearingImpaired: sdh, isEmbedded: true,
                          externalURL: nil, isSelected: false)
        }
        let badges = DetailFormatBadges.badges(
            for: source(range: .hdr10, fileName: "Show.S01E01.2160p.WEB-DL.mkv",
                        audio: [audio("truehd", profile: "atmos", layout: "7.1")],
                        subtitles: [sub("eia_608", sdh: false), sub("srt", sdh: true)]),
            edition: nil)
        XCTAssertEqual(badges, [.filled("4K"), .mark("HDR10"), .outlined("WEB-DL"), .dolby("ATMOS"),
                                .outlined("CC"), .outlined("SDH")])
    }

    /// The release is read from the file and its folder; a name without release tags gives nothing.
    func test_release_fromFileOrFolder() {
        func labels(_ name: String, fourK: Bool = false) -> [String] {
            DetailFormatBadges.Release(source: source(height: 1080, fileName: name)).labels(fourK: fourK)
        }
        XCTAssertEqual(labels("/Movies/Heat (1995)/Heat (1995).mkv"), [])
        XCTAssertEqual(labels("/Movies/Heat.1995.1080p.BluRay.REMUX.AVC-FGT/heat.mkv"), ["Blu-ray", "REMUX"])
        XCTAssertEqual(labels("Heat.1995.2160p.BluRay.mkv", fourK: true), ["UHD Blu-ray"])
        XCTAssertEqual(labels("Show.S01E01.1080p.WEB.h264-GRP.mkv"), ["WEB-DL"])
        // "Web" in a title, with no resolution beside it, is not a release.
        XCTAssertEqual(labels("/Movies/Charlotte's Web (2006)/Charlotte's Web (2006).mkv"), [])
        XCTAssertEqual(labels("Show.S01E01.720p.WEBRip.x264.mkv"), ["WEBRip"])
        XCTAssertEqual(labels("Show.S01E01.HDTV.x264.mkv"), ["HDTV"])
        XCTAssertEqual(labels("Movie.2001.DVDRip.XviD.avi"), ["DVD"])
        XCTAssertEqual(labels("C:\\Movies\\Heat (1995)\\Heat.1995.BDRemux.mkv"), ["Blu-ray", "REMUX"])
    }
}
