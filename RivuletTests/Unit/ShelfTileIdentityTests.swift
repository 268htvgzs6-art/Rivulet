// SPDX-License-Identifier: PolyForm-Noncommercial-1.0.0
// Copyright (C) 2025-2026 Bain Gurley

import UIKit
import XCTest
@testable import Rivulet

@MainActor
final class ShelfTileIdentityTests: XCTestCase {
    /// A row whose tiles show [a, b, c] while the live data reads [b, c]: Select must not act.
    func test_staleTile_isRefusedAndAsksForRebind() {
        let row = ShelfRowCell(frame: CGRect(x: 0, y: 0, width: 1920, height: 400))
        let shown = ["a", "b", "c"], live = ["b", "c"]
        row.cellProvider = { cv, ip in cv.dequeueReusableCell(withReuseIdentifier: PosterCell.reuseID, for: ip) }
        row.tileIdentity = { shown[safe: $0] }
        row.liveIdentity = { live[safe: $0] }
        var selected: [Int] = [], stale = 0
        row.onSelect = { selected.append($0) }
        row.onStale = { stale += 1 }
        row.configure(kind: .poster, realCount: 3, hasSkeleton: false, contentToken: 1, initialOffset: 0)
        row.layoutIfNeeded()
        row.rowCollectionView.layoutIfNeeded()

        row.collectionView(row.rowCollectionView, didSelectItemAt: IndexPath(item: 0, section: 0))
        XCTAssertTrue(selected.isEmpty)
        XCTAssertEqual(stale, 1)

        row.liveIdentity = { shown[safe: $0] }
        row.collectionView(row.rowCollectionView, didSelectItemAt: IndexPath(item: 0, section: 0))
        XCTAssertEqual(selected, [0])
    }
}
