// SPDX-License-Identifier: PolyForm-Noncommercial-1.0.0
// Copyright (C) 2026 Bain Gurley

import Foundation

extension EmbyProvider {
    /// The show's theme tune: one of its theme songs (a season or episode takes the series'),
    /// streamed the way the music player streams a track. Nil when the show has none, which is
    /// the case unless the server holds theme songs (a theme.mp3 beside the show, or a plugin).
    func themeMusicURL(for itemRef: MediaItemRef) async throws -> URL? {
        guard itemRef.providerID == id else { return nil }
        let result: EmbyQueryResult = try await client.get("Items/\(itemRef.itemID)/ThemeSongs", [
            URLQueryItem(name: "UserId", value: userID),
            URLQueryItem(name: "InheritFromParent", value: "true")
        ])
        guard let songID = ThemeBackdrop.pickClip(from: (result.items ?? []).map(\.id.value)) else { return nil }
        try Task.checkCancellation()
        return try await EmbyMusicProvider(self)
            .resolveStream(for: MediaItemRef(providerID: id, itemID: songID)).source.streamURL
    }
}
