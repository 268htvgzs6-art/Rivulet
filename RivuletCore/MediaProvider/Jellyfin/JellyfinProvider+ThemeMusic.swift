// SPDX-License-Identifier: PolyForm-Noncommercial-1.0.0
// Copyright (C) 2026 Bain Gurley

import Foundation

extension JellyfinProvider {
    /// The show's theme tune: one of its theme songs (a season or episode takes the series'),
    /// streamed the way the music player streams a track. Nil when the show has none, which is
    /// the case unless the server holds theme songs (a theme.mp3 beside the show, or a plugin).
    func themeMusicURL(for itemRef: MediaItemRef) async throws -> URL? {
        guard itemRef.providerID == id else { return nil }
        let result: JFQueryResult = try await client.get("Items/\(itemRef.itemID)/ThemeSongs", [
            URLQueryItem(name: "userId", value: userID),
            URLQueryItem(name: "inheritFromParent", value: "true")
        ])
        guard let songID = ThemeBackdrop.pickClip(from: (result.items ?? []).map(\.id)) else { return nil }
        try Task.checkCancellation()
        return try await JellyfinMusicProvider(self)
            .resolveStream(for: MediaItemRef(providerID: id, itemID: songID)).source.streamURL
    }
}
