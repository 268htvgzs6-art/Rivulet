import XCTest
@testable import Rivulet

/// The "works until" date read from the app's own signing profile (fork).
final class SigningExpiryTests: XCTestCase {

    private func profile(_ body: String) -> Data {
        let plist = """
        <?xml version="1.0" encoding="UTF-8"?>
        <!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
        <plist version="1.0"><dict><key>Name</key><string>Test</string>\(body)</dict></plist>
        """
        return Data([0x30, 0x82, 0x00, 0xFF]) + Data(plist.utf8) + Data([0xA0, 0x00, 0x31])
    }

    func test_date_isReadFromTheProfile() {
        let date = SigningExpiry.date(profile: profile("<key>ExpirationDate</key><date>2026-12-25T10:08:14Z</date>"))
        XCTAssertEqual(date, ISO8601DateFormatter().date(from: "2026-12-25T10:08:14Z"))
    }

    func test_noDate_withoutAReadableProfile() {
        XCTAssertNil(SigningExpiry.date(profile: nil))
        XCTAssertNil(SigningExpiry.date(profile: Data([0x00, 0x01])))
        XCTAssertNil(SigningExpiry.date(profile: profile("")))
    }

    func test_endingSoon_fromTwoDaysBefore() {
        let end = Date(timeIntervalSince1970: 1_800_000_000)
        XCTAssertFalse(SigningExpiry.isEndingSoon(end, now: end.addingTimeInterval(-49 * 3600)))
        XCTAssertTrue(SigningExpiry.isEndingSoon(end, now: end.addingTimeInterval(-47 * 3600)))
        XCTAssertTrue(SigningExpiry.isEndingSoon(end, now: end.addingTimeInterval(60)))
    }
}
