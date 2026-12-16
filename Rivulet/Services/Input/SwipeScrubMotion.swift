// SPDX-License-Identifier: PolyForm-Noncommercial-1.0.0
// Copyright (C) 2026 Bain Gurley

//
//  SwipeScrubMotion.swift
//  Rivulet
//
//  How the playhead moves during a VOD swipe scrub, one screen frame at a time
//  (fork). The finger sets a target (`SwipeScrubTransfer` turns its travel into
//  seconds); the playhead closes on that target every frame instead of jumping
//  to each touch sample, so the remote's uneven samples come out as one even
//  motion, as in Apple's player. A swipe still moving fast when the finger lifts
//  glides on and slows to a stop, with UIScrollView's normal deceleration; a
//  finger that stops before it lifts leaves the playhead where it stopped.
//  Everything is in seconds of video. Kept free of UIKit so it is testable; the
//  view model steps it from a display link.
//

import Foundation

nonisolated struct SwipeScrubMotion {

    /// How quickly the playhead closes on the finger: the gap shrinks by a factor
    /// of e every 50 ms, so it reads as attached to the finger while a sample that
    /// arrives late or bunched up is evened out.
    static let followTimeConstant: Double = 0.05
    /// How quickly a glide slows: UIScrollView's normal deceleration rate (0.998
    /// of the speed kept per millisecond) as a time constant, about 0.5 s. The
    /// glide covers its starting speed times this in all.
    static let glideTimeConstant: Double = -0.001 / log(0.998)
    /// The slowest finger speed at lift (points/sec) that glides: the speed where
    /// `SwipeScrubTransfer`'s fast-swipe gain begins (`accelOnsetSpeed`). A slower
    /// lift is a placing move and stops where the finger stops.
    static let flickSpeed: Double = 800
    /// The finger speed at lift from which all of the swipe's speed carries into
    /// the glide.
    static let fullFlickSpeed: Double = 2_000
    /// The finger must have moved this recently (seconds) when it lifts for the
    /// swipe to glide: a finger that rests before lifting has chosen its spot.
    static let flickRecency: TimeInterval = 0.08
    /// The longest step one frame integrates, so a hitch never throws the playhead.
    static let maxFrameStep: TimeInterval = 0.05

    /// Where the playhead is shown.
    private(set) var position: Double = 0
    /// Where the finger (or the glide) puts it.
    private(set) var target: Double = 0
    /// Seconds of video per second while gliding, 0 otherwise.
    private(set) var glideVelocity: Double = 0

    var isGliding: Bool { glideVelocity != 0 }
    /// Nothing left to move: no glide and the playhead is on its target.
    var isSettled: Bool { !isGliding && position == target }

    /// A new motion from where the playhead is now.
    mutating func begin(at time: Double) {
        position = time.isFinite ? time : 0
        target = position
        glideVelocity = 0
    }

    /// The finger moved: the target moves at once and any glide ends.
    mutating func moveTarget(by seconds: Double, duration: Double) {
        glideVelocity = 0
        guard seconds.isFinite else { return }
        target = Self.clamp(target + seconds, duration: duration)
    }

    /// The finger lifted while still moving at `velocity` seconds of video per
    /// second. A glide too short to see is not started.
    mutating func release(velocity: Double, duration: Double) {
        guard velocity.isFinite,
              abs(velocity) * Self.glideTimeConstant >= Self.glideStopDistance(duration: duration)
        else { glideVelocity = 0; return }
        glideVelocity = velocity
    }

    /// Stops where the playhead is shown now (a new touch caught the glide, or
    /// something else took over the scrub).
    mutating func stop() {
        target = position
        glideVelocity = 0
    }

    /// Advances one frame of `dt` seconds and returns the playhead's new place.
    @discardableResult
    mutating func step(dt rawDt: TimeInterval, duration: Double) -> Double {
        let dt = min(max(rawDt.isFinite ? rawDt : 0, 0), Self.maxFrameStep)
        if glideVelocity != 0 {
            // Exponential slow-down: over dt the glide covers v·τ·(1 − e^(−dt/τ)).
            let decay = exp(-dt / Self.glideTimeConstant)
            let unclamped = target + glideVelocity * Self.glideTimeConstant * (1 - decay)
            let next = Self.clamp(unclamped, duration: duration)
            glideVelocity *= decay
            // Ends at either end of the title, or once what is left would not show.
            if next != unclamped
                || abs(glideVelocity) * Self.glideTimeConstant < Self.glideStopDistance(duration: duration) {
                glideVelocity = 0
            }
            target = next
        }
        position += (target - position) * (1 - exp(-dt / Self.followTimeConstant))
        if !isGliding, abs(target - position) < Self.settleDistance(duration: duration) {
            position = target
        }
        position = Self.clamp(position, duration: duration)
        return position
    }

    /// How much of a lift's speed carries into the glide: none below
    /// `flickSpeed`, all from `fullFlickSpeed`, eased in between, so a swipe
    /// just over the line drifts a little instead of jumping into a full glide.
    static func glideShare(fingerSpeed: Double) -> Double {
        guard fingerSpeed.isFinite else { return 0 }
        let t = min(max((abs(fingerSpeed) - flickSpeed) / (fullFlickSpeed - flickSpeed), 0), 1)
        return t * t * (3 - 2 * t)
    }

    /// Close enough to snap onto the target: a 20,000th of the runtime (a third
    /// of a second on a 2-hour title, far under a point on the bar), at least 20 ms.
    static func settleDistance(duration: Double) -> Double {
        guard duration.isFinite, duration > 0 else { return 0.02 }
        return max(0.02, duration / 20_000)
    }

    /// A glide ends once what is left of it is under a 2,000th of the runtime
    /// (3.6 s on a 2-hour title, under a point on the bar), at least half a second.
    static func glideStopDistance(duration: Double) -> Double {
        guard duration.isFinite, duration > 0 else { return 0.5 }
        return max(0.5, duration / 2_000)
    }

    static func clamp(_ time: Double, duration: Double) -> Double {
        guard time.isFinite else { return 0 }
        guard duration.isFinite, duration > 0 else { return max(0, time) }
        return min(max(time, 0), duration)
    }
}
