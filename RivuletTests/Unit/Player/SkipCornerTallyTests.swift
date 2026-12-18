// SPDX-License-Identifier: PolyForm-Noncommercial-1.0.0
// Copyright (C) 2026 Bain Gurley

//
//  SkipCornerTallyTests.swift
//  RivuletTests
//
//  The corner chip's count of a run of skips (fork): no total on the first
//  press, the run's total from the second, a new run on a change of direction.
//

import XCTest
@testable import Rivulet

final class SkipCornerTallyTests: XCTestCase {

    func testOnePressShowsTheGlyphAlone() {
        var tally = SkipCornerTally()
        tally.add(.forward(15))
        XCTAssertNil(tally.totalText)
    }

    func testARunShowsItsTotal() {
        var tally = SkipCornerTally()
        tally.add(.forward(15))
        tally.add(.forward(15))
        XCTAssertEqual(tally.totalText, "+30s")
        tally.add(.forward(15))
        XCTAssertEqual(tally.totalText, "+45s")
    }

    func testAMinuteOrMoreReadsAsMinutesAndSeconds() {
        var tally = SkipCornerTally()
        for _ in 0..<6 { tally.add(.backward(15)) }
        XCTAssertEqual(tally.totalText, "\u{2212}1:30")
    }

    func testTurningAroundStartsANewRun() {
        var tally = SkipCornerTally()
        tally.add(.forward(15))
        tally.add(.forward(15))
        tally.add(.backward(15))
        XCTAssertNil(tally.totalText)
        XCTAssertFalse(tally.forward)
        XCTAssertEqual(tally.seconds, 15)
    }

    func testASummedSkipWithoutANumberedGlyphShowsItsTotal() {
        var tally = SkipCornerTally()
        tally.add(.forward(105))
        XCTAssertEqual(tally.totalText, "+1:45")
    }

    func testResetForgetsTheRun() {
        var tally = SkipCornerTally()
        tally.add(.forward(15))
        tally.add(.forward(15))
        tally.reset()
        tally.add(.forward(15))
        XCTAssertNil(tally.totalText)
    }
}
