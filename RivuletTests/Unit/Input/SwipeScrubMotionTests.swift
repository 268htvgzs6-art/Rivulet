// SPDX-License-Identifier: PolyForm-Noncommercial-1.0.0
// Copyright (C) 2026 Bain Gurley

import XCTest
@testable import Rivulet

/// The swipe scrub's frame-by-frame motion (fork): the playhead closes on the
/// finger's target every frame, settles onto it, glides on after a flick and
/// slows to a stop, and never leaves the title.
final class SwipeScrubMotionTests: XCTestCase {

    private let twoHours: Double = 7_200
    private let frame: Double = 1.0 / 60

    private func run(_ motion: inout SwipeScrubMotion, frames: Int, duration: Double) -> [Double] {
        (0..<frames).map { _ in motion.step(dt: frame, duration: duration) }
    }

    func test_followsTheTarget_smoothly_andSettlesOnIt() {
        var motion = SwipeScrubMotion()
        motion.begin(at: 100)
        motion.moveTarget(by: 30, duration: twoHours)
        let positions = run(&motion, frames: 60, duration: twoHours)
        // Moves every frame, never backwards, never past the finger.
        var previous = 100.0
        for position in positions {
            XCTAssertGreaterThanOrEqual(position, previous)
            XCTAssertLessThanOrEqual(position, 130)
            previous = position
        }
        // Most of the way within about 3 time constants (150 ms), then on it.
        XCTAssertGreaterThan(positions[8], 125)
        XCTAssertEqual(positions.last, 130)
        XCTAssertTrue(motion.isSettled)
    }

    func test_firstFrame_movesOnlyPartWay() {
        var motion = SwipeScrubMotion()
        motion.begin(at: 0)
        motion.moveTarget(by: 60, duration: twoHours)
        let first = motion.step(dt: frame, duration: twoHours)
        XCTAssertGreaterThan(first, 0)
        XCTAssertLessThan(first, 60)
    }

    func test_aLongHitch_isCappedToOneMaxStep() {
        var a = SwipeScrubMotion(), b = SwipeScrubMotion()
        a.begin(at: 0); b.begin(at: 0)
        a.moveTarget(by: 100, duration: twoHours); b.moveTarget(by: 100, duration: twoHours)
        XCTAssertEqual(a.step(dt: 2, duration: twoHours),
                       b.step(dt: SwipeScrubMotion.maxFrameStep, duration: twoHours), accuracy: 1e-9)
    }

    func test_target_isClampedToTheTitle() {
        var motion = SwipeScrubMotion()
        motion.begin(at: 10)
        motion.moveTarget(by: -60, duration: twoHours)
        XCTAssertEqual(motion.target, 0)
        motion.begin(at: twoHours - 5)
        motion.moveTarget(by: 60, duration: twoHours)
        XCTAssertEqual(motion.target, twoHours)
    }

    func test_glide_carriesOn_slowsDown_andStops() {
        var motion = SwipeScrubMotion()
        motion.begin(at: 1_000)
        motion.release(velocity: 300, duration: twoHours)
        XCTAssertTrue(motion.isGliding)
        var previous = 1_000.0
        var lastStep = Double.infinity
        var frames = 0
        while !motion.isSettled && frames < 600 {
            let position = motion.step(dt: frame, duration: twoHours)
            XCTAssertGreaterThanOrEqual(position, previous)
            frames += 1
            // Slows down once the playhead has caught up with the glide (the
            // last frame snaps onto the target, a step of its own).
            if frames > 20, !motion.isSettled { XCTAssertLessThanOrEqual(position - previous, lastStep + 1e-9) }
            lastStep = position - previous
            previous = position
        }
        XCTAssertTrue(motion.isSettled, "a glide ends")
        XCTAssertLessThan(frames, 180, "within about 3 s")
        // Covers about speed × time constant, less the invisible tail it drops.
        let expected = 300 * SwipeScrubMotion.glideTimeConstant
        XCTAssertEqual(previous - 1_000, expected, accuracy: SwipeScrubMotion.glideStopDistance(duration: twoHours) + 0.5)
    }

    func test_glide_stopsAtTheEnd() {
        var motion = SwipeScrubMotion()
        motion.begin(at: twoHours - 10)
        motion.release(velocity: 600, duration: twoHours)
        _ = run(&motion, frames: 120, duration: twoHours)
        XCTAssertFalse(motion.isGliding)
        XCTAssertEqual(motion.position, twoHours)
    }

    func test_backwardGlide_stopsAtZero() {
        var motion = SwipeScrubMotion()
        motion.begin(at: 5)
        motion.release(velocity: -600, duration: twoHours)
        _ = run(&motion, frames: 120, duration: twoHours)
        XCTAssertEqual(motion.position, 0)
        XCTAssertTrue(motion.isSettled)
    }

    func test_tooSlowARelease_doesNotGlide() {
        var motion = SwipeScrubMotion()
        motion.begin(at: 100)
        motion.release(velocity: 0.5, duration: twoHours)
        XCTAssertFalse(motion.isGliding)
        XCTAssertTrue(motion.isSettled)
    }

    func test_theFingerMoving_endsAGlide() {
        var motion = SwipeScrubMotion()
        motion.begin(at: 100)
        motion.release(velocity: 300, duration: twoHours)
        _ = run(&motion, frames: 5, duration: twoHours)
        motion.moveTarget(by: -1, duration: twoHours)
        XCTAssertFalse(motion.isGliding)
    }

    func test_stop_freezesWhereShown() {
        var motion = SwipeScrubMotion()
        motion.begin(at: 100)
        motion.moveTarget(by: 50, duration: twoHours)
        let shown = motion.step(dt: frame, duration: twoHours)
        motion.stop()
        XCTAssertTrue(motion.isSettled)
        XCTAssertEqual(motion.step(dt: frame, duration: twoHours), shown)
    }

    func test_glideShare_isNoneBelowTheFlickSpeed_allFromFull_andEasedBetween() {
        for speed in [0.0, 300, 799.9, SwipeScrubMotion.flickSpeed, -700, .nan] {
            XCTAssertEqual(SwipeScrubMotion.glideShare(fingerSpeed: speed), 0, "speed \(speed)")
        }
        for speed in [SwipeScrubMotion.fullFlickSpeed, 3_000, -5_000] {
            XCTAssertEqual(SwipeScrubMotion.glideShare(fingerSpeed: speed), 1, "speed \(speed)")
        }
        var previous = 0.0
        for step in 0...120 {
            let speed = SwipeScrubMotion.flickSpeed + Double(step) * 10
            let share = SwipeScrubMotion.glideShare(fingerSpeed: speed)
            XCTAssertGreaterThanOrEqual(share, previous)
            XCTAssertLessThanOrEqual(share, 1)
            previous = share
        }
        XCTAssertLessThan(SwipeScrubMotion.glideShare(fingerSpeed: 1_000), 0.1, "just over the line drifts a little")
    }

    func test_invalidInput_neverProducesNaN() {
        var motion = SwipeScrubMotion()
        motion.begin(at: .nan)
        motion.moveTarget(by: .infinity, duration: twoHours)
        motion.release(velocity: .nan, duration: twoHours)
        let position = motion.step(dt: .nan, duration: .nan)
        XCTAssertTrue(position.isFinite)
    }
}
