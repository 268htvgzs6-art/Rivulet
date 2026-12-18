// SPDX-License-Identifier: PolyForm-Noncommercial-1.0.0
// Copyright (C) 2025-2026 Bain Gurley

//
//  CaptionSizingTests.swift
//  RivuletTests
//
//  Pins caption point size to what AVKit renders (#299, #422). Measured on the
//  tvOS 27.0 simulator against AVPlayerViewController captioning a black HLS
//  stream, one caption profile at a time, compared by ink width and height.
//

import XCTest
@testable import Rivulet

final class CaptionSizingTests: XCTestCase {

    private let presentationHeight: CGFloat = 1080

    /// What AVKit draws at each value the system can report, for any style other
    /// than the built-in Default (edited styles, copies of Default, Classic).
    private let avkitSizes: [(reported: CGFloat, points: CGFloat)] = [
        (0.35, 18.3), (0.60, 31.2), (1.00, 51.9), (1.50, 78.0), (2.00, 104.0)
    ]

    /// AVKit's two-line pitch at Default (46.2pt), 1.0 (51.9pt) and 1.5 (78pt): 66, 76 and 112pt.
    func test_lineSpacing_givesAVKitsLinePitch() {
        for (size, pitch) in [(CGFloat(46.2), CGFloat(66)), (51.9, 76), (78, 112)] {
            let font = UIFont.systemFont(ofSize: size)
            XCTAssertEqual(font.lineHeight + CaptionOverlayView.Metrics.lineSpacing(for: font), pitch, accuracy: 1.5)
        }
    }

    func test_pointSize_matchesAVKitAtEveryReportableSize() {
        for expected in avkitSizes {
            let size = CaptionOverlayView.Metrics.pointSize(
                presentationHeight: presentationHeight, fontScale: expected.reported)
            XCTAssertEqual(size, expected.points, accuracy: 0.6,
                           "At reported \(expected.reported) AVKit draws "
                           + "\(expected.points)pt, got \(size)pt.")
        }
    }

    /// Apple's built-in Default style reports 1.0 but draws 46.2pt, about 11%
    /// under every other style at 1.0. #422 was an edited style drawn at 46.2.
    func test_pointSize_systemDefaultStyle_drawsSmallerThanAnEditedStyleAtTheSameSize() {
        let systemDefault = CaptionOverlayView.Metrics.pointSize(
            presentationHeight: presentationHeight, fontScale: 1.0, isSystemDefault: true)
        let edited = CaptionOverlayView.Metrics.pointSize(
            presentationHeight: presentationHeight, fontScale: 1.0)
        XCTAssertEqual(systemDefault, 46.2, accuracy: 0.6)
        XCTAssertEqual(edited, 51.9, accuracy: 0.6)
    }

    /// Apple's edges (MediaToolbox): the offset and stroke both ease off above 60pt.
    func test_edgeMetrics_followApplesRenderer() {
        typealias M = CaptionOverlayView.Metrics
        XCTAssertEqual(M.edgeOffset(pointSize: 52), 4.59, accuracy: 0.01)
        XCTAssertEqual(M.edgeOffset(pointSize: 78), 4.59, accuracy: 0.01)
        XCTAssertEqual(M.strokeWidthPercent(pointSize: 52, edge: .uniform), 19.44, accuracy: 0.01)
        XCTAssertEqual(M.strokeWidthPercent(pointSize: 78, edge: .uniform), 15.52, accuracy: 0.01)
        XCTAssertEqual(M.strokeWidthPercent(pointSize: 52, edge: .dropShadow), 5.56, accuracy: 0.01)
    }

    /// Subtitle Size (fork) multiplies whatever the system style gives, Default included.
    func test_pointSize_subtitleSize_multipliesTheSystemSize() {
        typealias M = CaptionOverlayView.Metrics
        let edited = M.pointSize(presentationHeight: presentationHeight, fontScale: 1.0)
        XCTAssertEqual(M.pointSize(presentationHeight: presentationHeight, fontScale: 1.0, sizeScale: 1.5),
                       (edited * 1.5).rounded())
        let systemDefault = M.pointSize(presentationHeight: presentationHeight, fontScale: 1.0, isSystemDefault: true)
        XCTAssertEqual(M.pointSize(presentationHeight: presentationHeight, fontScale: 1.0,
                                   isSystemDefault: true, sizeScale: 0.5),
                       (systemDefault * 0.5).rounded())
    }

    /// Picture cues scale together about their bottom centre, keeping their gaps.
    func test_scaledPictureFrames_growAboutTheBottomCentre_andKeepTheirGaps() {
        let picture = CGRect(x: 0, y: 0, width: 1920, height: 1080)
        let top = CGRect(x: 760, y: 880, width: 400, height: 50)
        let bottom = CGRect(x: 710, y: 940, width: 500, height: 50)
        let scaled = CaptionOverlayView.Metrics.scaledPictureFrames([top, bottom], by: 2, within: picture)
        XCTAssertEqual(scaled[1], CGRect(x: 460, y: 890, width: 1000, height: 100))
        XCTAssertEqual(scaled[0], CGRect(x: 560, y: 770, width: 800, height: 100))
        XCTAssertLessThanOrEqual(scaled[0].maxY, scaled[1].minY)
        XCTAssertEqual(CaptionOverlayView.Metrics.scaledPictureFrames([top], by: 1, within: picture), [top])
    }

    /// A scaled cue near the edge moves back onto the picture.
    func test_scaledPictureFrames_stayOnThePicture() {
        let picture = CGRect(x: 0, y: 140, width: 1920, height: 800)
        let cue = CGRect(x: 1700, y: 880, width: 200, height: 50)
        let scaled = CaptionOverlayView.Metrics.scaledPictureFrames([cue], by: 2, within: picture)[0]
        XCTAssertEqual(scaled.size, CGSize(width: 400, height: 100))
        XCTAssertLessThanOrEqual(scaled.maxX, picture.maxX)
        XCTAssertLessThanOrEqual(scaled.maxY, picture.maxY)
    }

    /// A degenerate layout pass must not collapse captions to nothing.
    func test_pointSize_withZeroHeight_fallsBackToTheAssumedPresentation() {
        let size = CaptionOverlayView.Metrics.pointSize(presentationHeight: 0, fontScale: 1.0,
                                                        isSystemDefault: true)
        XCTAssertEqual(size, 46.2, accuracy: 0.6)
    }

    /// An unset or out-of-range system value reads as "no scaling". The API
    /// reports 1.0 for anything off its five-bucket ladder.
    func test_fontScale_treatsNonPositiveAsUnscaled() {
        XCTAssertEqual(CaptionAppearance.fontScale(forRelativeSize: 0), 1.0)
        XCTAssertEqual(CaptionAppearance.fontScale(forRelativeSize: -1), 1.0)
    }

    /// Every value the API can actually return must pass through untouched; the
    /// clamp is a sanity net and must never bind on a real setting.
    func test_fontScale_passesThroughEveryReportableValue() {
        for reported in [0.35, 0.6, 1.0, 1.5, 2.0] as [CGFloat] {
            XCTAssertEqual(CaptionAppearance.fontScale(forRelativeSize: reported), reported,
                           "The clamp must not alter \(reported), which tvOS really reports.")
        }
    }
}
