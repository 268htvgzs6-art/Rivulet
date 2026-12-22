// SPDX-License-Identifier: PolyForm-Noncommercial-1.0.0
// Copyright (C) 2025-2026 Bain Gurley

//
//  EmbyWatchStateTests.swift
//  RivuletTests
//
//  Marking a series or season played goes to the server as one native call (measured live: every
//  episode under it flips).
//

import XCTest
@testable import Rivulet

@MainActor
final class EmbyWatchStateTests: XCTestCase {
    private let server = FakeEmbyServer()
    private let uid = EmbyLiveFixtures.userID
    private typealias Fixtures = EmbyPlaylistFixtures

    private func provider() -> EmbyProvider {
        EmbyProvider(serverID: "srv", displayName: "Emby", userID: uid, policy: EmbySession.Policy(),
                     client: EmbyClient(baseURL: EmbyBrowseFixtures.baseURL, token: "tok", transport: server.transport))
    }

    private func ref(_ id: String) -> MediaItemRef { MediaItemRef(providerID: "emby:srv", itemID: id) }

    override func tearDown() async throws {
        XCTAssertEqual(server.headerProblems, [])
        try await super.tearDown()
    }

    // MARK: - Mark played

    func test_markPlayed_onASeriesIsOneNativeCall() async throws {
        server.respond("/Users/\(uid)/PlayedItems/1661", method: "POST", body: Fixtures.seriesPlayed)
        try await provider().markPlayed(ref("1661"))
        XCTAssertEqual(server.requests.map { "\($0.httpMethod ?? "") \($0.url!.path)" }, ["POST /Users/\(uid)/PlayedItems/1661"])
    }

    func test_markUnplayed_onASeasonIsOneNativeCall() async throws {
        server.respond("/Users/\(uid)/PlayedItems/1663", method: "DELETE", body: Fixtures.seriesPlayed)
        try await provider().markUnplayed(ref("1663"))
        XCTAssertEqual(server.requests.map { "\($0.httpMethod ?? "") \($0.url!.path)" }, ["DELETE /Users/\(uid)/PlayedItems/1663"])
    }
}
