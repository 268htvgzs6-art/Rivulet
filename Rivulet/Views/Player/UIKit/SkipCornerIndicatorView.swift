// SPDX-License-Identifier: PolyForm-Noncommercial-1.0.0
// Copyright (C) 2026 Bain Gurley

//
//  SkipCornerIndicatorView.swift
//  Rivulet
//
//  The small glass chip in the bottom-right corner that answers a skip while
//  the controls are hidden (fork). A skip no longer brings the bar up over the
//  picture: the chip shows the skip's glyph (gobackward.15, goforward.15) and,
//  from the second press of a run, the run's total, then fades on its own.
//  With the controls up, the bar's own glyph answers instead.
//

import UIKit

/// What the chip says for a run of skips. Pure, so the counting is testable.
struct SkipCornerTally: Equatable {
    private(set) var forward = true
    private(set) var seconds = 0
    private(set) var presses = 0
    /// The last glyph carries its number (SF Symbols has goforward.15, .30 and a few more).
    private var glyphShowsNumber = true

    /// Adds a press. A press the other way starts a new run.
    mutating func add(_ indicator: SeekIndicator) {
        let isForward: Bool
        if case .forward = indicator { isForward = true } else { isForward = false }
        if presses == 0 || isForward != forward {
            seconds = 0
            presses = 0
        }
        forward = isForward
        seconds += indicator.seconds
        presses += 1
        glyphShowsNumber = indicator.systemImage.contains(".")
    }

    mutating func reset() { self = SkipCornerTally() }

    /// "+45s", "−1:30": the run so far, shown from its second press on, or at once
    /// when quick presses arrive as one skip whose glyph has no number (fast presses
    /// are summed before they reach the player).
    var totalText: String? {
        guard presses >= 2 || !glyphShowsNumber else { return nil }
        let sign = forward ? "+" : "\u{2212}"
        let body = seconds < 60 ? "\(seconds)s" : String(format: "%ld:%02ld", seconds / 60, seconds % 60)
        return sign + body
    }
}

final class SkipCornerIndicatorView: UIView {

    /// How long the chip stays after the last press before it fades.
    static let holdDuration: TimeInterval = 1.5
    private static let fadeInDuration: TimeInterval = 0.15
    private static let fadeOutDuration: TimeInterval = 0.3
    private static let glyphConfig = UIImage.SymbolConfiguration(pointSize: 26, weight: .semibold)

    private let effectView: UIVisualEffectView
    private let stack = UIStackView()
    private let glyph = UIImageView()
    private let totalLabel = UILabel()
    private var tally = SkipCornerTally()
    private var hideWork: DispatchWorkItem?
    /// Bumped on every show and dismiss, so a stale fade's completion can't end a newer run.
    private var generation = 0

    /// On screen: up, or still fading out. Back closes it then, and stays in the player.
    private(set) var isShowing = false

    override init(frame: CGRect) {
        // The Skip pill's glass, so the two read as one family in that corner.
        effectView = UIVisualEffectView(effect: TransportControlButton.glassEffect())
        super.init(frame: frame)
        isUserInteractionEnabled = false
        alpha = 0

        effectView.isUserInteractionEnabled = false
        effectView.clipsToBounds = true
        addSubview(effectView)

        glyph.tintColor = .white
        glyph.contentMode = .center
        glyph.setContentHuggingPriority(.required, for: .horizontal)
        totalLabel.font = .monospacedDigitSystemFont(ofSize: 24, weight: .semibold)
        totalLabel.textColor = .white
        totalLabel.isHidden = true

        stack.axis = .horizontal
        stack.alignment = .center
        stack.spacing = 8
        stack.addArrangedSubview(glyph)
        stack.addArrangedSubview(totalLabel)
        effectView.contentView.addSubview(stack)

        [effectView, stack, glyph].forEach { $0.translatesAutoresizingMaskIntoConstraints = false }
        NSLayoutConstraint.activate([
            effectView.topAnchor.constraint(equalTo: topAnchor),
            effectView.leadingAnchor.constraint(equalTo: leadingAnchor),
            effectView.trailingAnchor.constraint(equalTo: trailingAnchor),
            effectView.bottomAnchor.constraint(equalTo: bottomAnchor),

            stack.topAnchor.constraint(equalTo: effectView.contentView.topAnchor, constant: 10),
            stack.bottomAnchor.constraint(equalTo: effectView.contentView.bottomAnchor, constant: -10),
            stack.leadingAnchor.constraint(equalTo: effectView.contentView.leadingAnchor, constant: 16),
            stack.trailingAnchor.constraint(equalTo: effectView.contentView.trailingAnchor, constant: -16),

            glyph.widthAnchor.constraint(equalToConstant: 33),
            glyph.heightAnchor.constraint(equalToConstant: 35),
        ])
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        effectView.layer.cornerRadius = bounds.height / 2
        effectView.layer.cornerCurve = .continuous
    }

    /// One skip: the chip comes up (or stays up), counts the press, and fades
    /// `holdDuration` after the last one.
    func show(_ indicator: SeekIndicator) {
        if !isShowing { tally.reset() }
        tally.add(indicator)
        generation += 1
        isShowing = true

        glyph.image = UIImage(systemName: indicator.systemImage, withConfiguration: Self.glyphConfig)
        let total = tally.totalText
        totalLabel.text = total
        // Grows leftward from its corner without animating the new width.
        UIView.performWithoutAnimation {
            totalLabel.isHidden = total == nil
            superview?.layoutIfNeeded()
        }

        UIView.animate(withDuration: Self.fadeInDuration, delay: 0,
                       options: [.curveEaseOut, .beginFromCurrentState]) {
            self.alpha = 1
        }

        hideWork?.cancel()
        let work = DispatchWorkItem { [weak self] in self?.dismiss(animated: true) }
        hideWork = work
        DispatchQueue.main.asyncAfter(deadline: .now() + Self.holdDuration, execute: work)
    }

    /// Takes the chip away: at the end of its time, when the controls come up,
    /// or on Back.
    func dismiss(animated: Bool) {
        hideWork?.cancel()
        hideWork = nil
        guard isShowing else { return }
        generation += 1
        let ending = generation
        let finish = { [weak self] in
            guard let self, self.generation == ending else { return }
            self.isShowing = false
            self.tally.reset()
        }
        if animated {
            UIView.animate(withDuration: Self.fadeOutDuration, delay: 0,
                           options: [.curveEaseIn, .beginFromCurrentState]) {
                self.alpha = 0
            } completion: { _ in finish() }
        } else {
            layer.removeAllAnimations()
            alpha = 0
            finish()
        }
    }
}
