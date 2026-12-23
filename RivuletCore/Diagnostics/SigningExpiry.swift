// SPDX-License-Identifier: PolyForm-Noncommercial-1.0.0
// Copyright (C) 2025-2026 Bain Gurley

// When a self-installed copy stops opening (fork): the date in the provisioning profile Xcode
// embeds in the app, 7 days after signing with a free Apple ID. Read from the app's own file;
// nothing is asked of anyone. App Store and TestFlight builds carry no profile, so no date.

import Foundation

nonisolated enum SigningExpiry {

    static let date: Date? = date(
        profile: Bundle.main.url(forResource: "embedded", withExtension: "mobileprovision")
            .flatMap { try? Data(contentsOf: $0) })

    /// The profile is a plist inside a CMS signature: binary bytes on both sides.
    static func date(profile: Data?) -> Date? {
        guard let profile,
              let start = profile.range(of: Data("<?xml".utf8)),
              let end = profile.range(of: Data("</plist>".utf8), in: start.lowerBound..<profile.endIndex),
              let plist = try? PropertyListSerialization.propertyList(
                  from: profile.subdata(in: start.lowerBound..<end.upperBound), format: nil) as? [String: Any]
        else { return nil }
        return plist["ExpirationDate"] as? Date
    }

    /// How long before the end Home says so.
    static let warningLead: TimeInterval = 2 * 24 * 60 * 60

    static func isEndingSoon(_ date: Date, now: Date = Date()) -> Bool {
        date.timeIntervalSince(now) <= warningLead
    }
}
