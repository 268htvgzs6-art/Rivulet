// SPDX-License-Identifier: PolyForm-Noncommercial-1.0.0
// Copyright (C) 2025-2026 Bain Gurley

import UIKit

/// A title's file formats on the detail page, as the Apple TV app shows them (fork, ported from the
/// iOS build's IOSFormatBadges): 4K and HD filled with the text cut out; Dolby Vision, HDR10+, HDR10,
/// HLG, Dolby Atmos and DTS:X as their logos; and the rest outlined: the disc or stream the file came
/// from (read from its name on the server), IMAX, CC, SDH and AD. Channels and plain codecs are left
/// to the Info popup, and the edition to the year and runtime text. No 3D badge (the owner's call).
/// Nothing is looked up elsewhere.
enum DetailFormatBadges {
    enum Badge: Hashable {
        case filled(String)
        case outlined(String)
        /// The Dolby mark over its product name, "VISION" or "ATMOS".
        case dolby(String)
        /// A format's own wordmark: "HDR10+", "HDR10", "HLG" or "dts:X".
        case mark(String)
    }

    /// 4K, the range, the source and IMAX, then the sound, then CC, SDH and AD.
    /// `edition` is the one the year and runtime text shows: with one, IMAX is not read from the name.
    static func badges(for source: MediaSource, edition: String?) -> [Badge] {
        var badges: [Badge] = []
        if let definition = source.definitionBadge { badges.append(.filled(definition)) }
        let release = Release(source: source)
        for range in source.rangeBadges {
            switch range {
            case "DV": badges.append(.dolby("VISION"))
            // The server reports HDR10 for an HDR10+ file it can't see the metadata of; the release name can.
            // Read only on top of an HDR10 stream, so a name never makes an SDR file HDR.
            case "HDR": badges.append(.mark(release.saysHDR10Plus ? "HDR10+" : "HDR10"))
            default: badges.append(.mark(range))
            }
        }
        badges += release.labels(fourK: source.definitionBadge == "4K").map(Badge.outlined)
        let hasEdition = !(edition?.trimmingCharacters(in: .whitespaces).isEmpty ?? true)
        if !hasEdition, release.isIMAX { badges.append(.outlined("IMAX")) }
        if let sound = source.audioBadge {
            if sound.hasSuffix("Atmos") {
                badges.append(.dolby("ATMOS"))
            } else if sound.hasPrefix("DTS-X") {
                badges.append(.mark("dts:X"))
            }
        }
        for access in source.detailBadges where ["CC", "SDH", "AD"].contains(access) {
            badges.append(.outlined(access))
        }
        return badges
    }

    /// What the file's name says about where it came from: "UHD Blu-ray", "Blu-ray", "REMUX",
    /// "WEB-DL", "WEBRip", "HDTV", "DVD". Names without release tags give nothing.
    struct Release {
        let tokens: Set<String>
        let squashed: String
        /// Only read on top of an HDR10 stream, so a name can't make an SDR file HDR.
        let saysHDR10Plus: Bool

        init(source: MediaSource) {
            // The file and its folder: a renamed file often keeps the release in the folder's name.
            let path = (source.fileName ?? "").replacingOccurrences(of: "\\", with: "/")
            let parts = path.split(separator: "/").suffix(2).joined(separator: " ").lowercased()
            tokens = Set(parts.split { !$0.isLetter && !$0.isNumber }.map(String.init))
            squashed = parts.filter { $0.isLetter || $0.isNumber }
            saysHDR10Plus = parts.contains("hdr10+") || squashed.contains("hdr10plus")
        }

        var isIMAX: Bool { tokens.contains("imax") }

        /// A release name carries its resolution; a title that merely has "Web" in it does not.
        private var hasResolution: Bool { !tokens.isDisjoint(with: ["480p", "576p", "720p", "1080p", "2160p", "4k"]) }

        func labels(fourK: Bool) -> [String] {
            var labels: [String] = []
            let bluRay = squashed.contains("bluray") || tokens.contains("bdrip") || tokens.contains("brrip")
                || tokens.contains("bdremux") || tokens.contains("bd25") || tokens.contains("bd50")
            if bluRay {
                labels.append(fourK || tokens.contains("uhd") ? "UHD Blu-ray" : "Blu-ray")
            } else if squashed.contains("webdl") || (tokens.contains("web") && hasResolution) {
                labels.append("WEB-DL")
            } else if tokens.contains("webrip") {
                labels.append("WEBRip")
            } else if tokens.contains("hdtv") {
                labels.append("HDTV")
            } else if tokens.contains(where: { $0.hasPrefix("dvd") }) {
                labels.append("DVD")
            }
            if tokens.contains("remux") || tokens.contains("bdremux") { labels.append("REMUX") }
            return labels
        }
    }
}

// MARK: - Drawing

@MainActor
extension DetailFormatBadges {
    /// The boxes' height, Apple's badge cap; the logos get 2 pt more, as on iOS. Every size below
    /// is the iOS build's, scaled from its 16 pt badge.
    static let height: CGFloat = 22
    /// Between two badges; the iOS build's 7 pt at its 16 pt badge height.
    static let spacing: CGFloat = 10

    /// One badge as a fixed-size image, drawn in `gray`, the one tone of the whole row.
    static func view(for badge: Badge, gray: UIColor) -> UIView {
        let image: UIImage
        let name: String
        switch badge {
        case .filled(let text):
            image = boxImage(text, filled: true, gray: gray)
            name = text
        case .outlined(let text):
            image = boxImage(text, filled: false, gray: gray)
            name = text
        case .dolby(let product):
            image = dolbyImage(product, gray: gray)
            name = product == "VISION" ? "Dolby Vision" : "Dolby Atmos"
        case .mark(let mark):
            image = markImage(mark, gray: gray)
            name = mark == "dts:X" ? "DTS:X" : mark
        }
        let view = UIImageView(image: image)
        view.translatesAutoresizingMaskIntoConstraints = false
        view.isAccessibilityElement = true
        view.accessibilityLabel = name
        NSLayoutConstraint.activate([
            view.widthAnchor.constraint(equalToConstant: image.size.width),
            view.heightAnchor.constraint(equalToConstant: image.size.height)
        ])
        return view
    }

    /// A small rounded badge: filled, with its text cut out so the page shows through (Apple's 4K), or outlined.
    private static func boxImage(_ text: String, filled: Bool, gray: UIColor) -> UIImage {
        let font = UIFont.systemFont(ofSize: height * 0.66, weight: .bold)
        let string = text as NSString
        let attributes: [NSAttributedString.Key: Any] = [.font: font, .foregroundColor: filled ? UIColor.black : gray]
        let textWidth = string.size(withAttributes: attributes).width
        let size = CGSize(width: (textWidth + height * 0.48).rounded(.up), height: height)
        let radius = height * 0.26
        return UIGraphicsImageRenderer(size: size).image { context in
            let rect = CGRect(origin: .zero, size: size)
            if filled {
                gray.setFill()
                UIBezierPath(roundedRect: rect, cornerRadius: radius).fill()
                // Whatever is drawn next erases the fill.
                context.cgContext.setBlendMode(.destinationOut)
            } else {
                let line = max(1, height / 13)
                let border = UIBezierPath(roundedRect: rect.insetBy(dx: line / 2, dy: line / 2),
                                          cornerRadius: radius - line / 2)
                border.lineWidth = line
                gray.setStroke()
                border.stroke()
            }
            // The caps centred on the badge.
            let baseline = (height + font.capHeight) / 2
            string.draw(at: CGPoint(x: (size.width - textWidth) / 2, y: baseline - font.ascender),
                        withAttributes: attributes)
        }
    }

    /// The Dolby mark with "Dolby" beside it and the product name under both, as the Apple TV app
    /// draws Dolby Vision and Dolby Atmos.
    private static func dolbyImage(_ product: String, gray: UIColor) -> UIImage {
        let wordFont = UIFont.systemFont(ofSize: height * 0.66, weight: .medium)
        let productFont = UIFont.systemFont(ofSize: height * 0.38, weight: .semibold)
        let word = tracked("Dolby", font: wordFont, tracking: 0, color: gray)
        let name = tracked(product, font: productFont, tracking: height * 0.03, color: gray)
        let markSize = CGSize(width: height * 0.72, height: height * 0.46)
        let spacing = height * 0.08
        let topWidth = markSize.width + spacing + word.size().width
        let nameWidth = name.size().width
        // The two lines sit as on iOS: the product's line box right under the word's.
        let nameCapTop = -wordFont.descender + productFont.ascender - productFont.capHeight
        let blockHeight = wordFont.capHeight + nameCapTop + productFont.capHeight
        let size = CGSize(width: max(topWidth, nameWidth).rounded(.up), height: height + 2)
        return UIGraphicsImageRenderer(size: size).image { _ in
            let wordBaseline = ((size.height - blockHeight) / 2 + wordFont.capHeight).rounded()
            let topX = (size.width - topWidth) / 2
            // The double D centred on the caps of "Dolby".
            gray.setFill()
            doubleD(in: CGRect(x: topX, y: wordBaseline - wordFont.capHeight / 2 - markSize.height / 2,
                               width: markSize.width, height: markSize.height)).fill()
            word.draw(at: CGPoint(x: topX + markSize.width + spacing, y: wordBaseline - wordFont.ascender))
            let nameBaseline = wordBaseline + nameCapTop + productFont.capHeight
            name.draw(at: CGPoint(x: (size.width - nameWidth) / 2, y: nameBaseline - productFont.ascender))
        }
    }

    /// A format's wordmark, drawn like its logo in the Dolby mark's gray: heavy and tight, with
    /// HDR10+'s plus raised, and DTS:X's "dts" in lower case.
    private static func markImage(_ mark: String, gray: UIColor) -> UIImage {
        let plus = mark.hasSuffix("+")
        let mainFont = UIFont.systemFont(ofSize: height * 0.84, weight: .black)
        let plusFont = UIFont.systemFont(ofSize: height * 0.62, weight: .black)
        let main = tracked(plus ? String(mark.dropLast()) : mark, font: mainFont, tracking: -height * 0.03, color: gray)
        let raised = NSAttributedString(string: "+", attributes: [.font: plusFont, .foregroundColor: gray])
        let mainWidth = main.size().width
        let spacing = height * 0.02
        let width = mainWidth + (plus ? spacing + raised.size().width : 0)
        let size = CGSize(width: width.rounded(.up), height: height + 2)
        return UIGraphicsImageRenderer(size: size).image { _ in
            let baseline = ((size.height + mainFont.capHeight) / 2).rounded()
            main.draw(at: CGPoint(x: 0, y: baseline - mainFont.ascender))
            if plus {
                raised.draw(at: CGPoint(x: mainWidth + spacing, y: baseline - height * 0.24 - plusFont.ascender))
            }
        }
    }

    /// `text` with `tracking` between its letters (none after the last, so it centres true).
    private static func tracked(_ text: String, font: UIFont, tracking: CGFloat, color: UIColor) -> NSAttributedString {
        let string = NSMutableAttributedString(string: text, attributes: [.font: font, .foregroundColor: color])
        let length = (text as NSString).length
        if tracking != 0, length > 1 {
            string.addAttribute(.kern, value: tracking, range: NSRange(location: 0, length: length - 1))
        }
        return string
    }

    /// Two D's back to back, their round sides meeting in the middle.
    private static func doubleD(in rect: CGRect) -> UIBezierPath {
        let half = rect.width / 2
        let gap = rect.width * 0.04
        let radius = rect.height / 2
        let path = UIBezierPath()
        // Left: flat on the left, round on the right (UIKit's clockwise is the screen's).
        let leftCurve = rect.minX + half - gap / 2 - radius
        path.move(to: CGPoint(x: rect.minX, y: rect.minY))
        path.addLine(to: CGPoint(x: leftCurve, y: rect.minY))
        path.addArc(withCenter: CGPoint(x: leftCurve, y: rect.midY), radius: radius,
                    startAngle: -.pi / 2, endAngle: .pi / 2, clockwise: true)
        path.addLine(to: CGPoint(x: rect.minX, y: rect.maxY))
        path.close()
        // Right: round on the left, flat on the right.
        let rightCurve = rect.minX + half + gap / 2 + radius
        path.move(to: CGPoint(x: rect.maxX, y: rect.minY))
        path.addLine(to: CGPoint(x: rightCurve, y: rect.minY))
        path.addArc(withCenter: CGPoint(x: rightCurve, y: rect.midY), radius: radius,
                    startAngle: -.pi / 2, endAngle: .pi / 2, clockwise: false)
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
        path.close()
        return path
    }
}
