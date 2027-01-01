import Foundation
import XCTest
import WebKit
@testable import DarkelfPrivacyCore

final class ProtectedDatabaseTests: XCTestCase {

    func testDefaultProtection() throws {

        let result = try ProtectedDatabase.prepare("""
        ||tracker.example^
        ##.advertisement
        """)

        XCTAssertFalse(result.networkRequested)
        XCTAssertFalse(result.networkActive)
        XCTAssertTrue(result.cosmeticActive)

        print("PASS: Conservative default protection")
    }

    func testApprovedNetwork() throws {

        let result = try ProtectedDatabase.prepare(
            """
            ||tracker.example^
            @@||tracker.example/allowed
            ##.advertisement
            """,
            enableNetwork: true
        )

        XCTAssertTrue(result.networkApproved)
        XCTAssertTrue(result.networkActive)
        XCTAssertTrue(result.cosmeticActive)

        print("PASS: Compatible network database approved")
    }

    func testRejectedNetworkFallback() throws {

        let result = try ProtectedDatabase.prepare(
            """
            ||tracker.example^
            @@||tracker.example^$unsupported
            ##.advertisement
            """,
            enableNetwork: true
        )

        XCTAssertTrue(result.networkRequested)
        XCTAssertFalse(result.networkApproved)
        XCTAssertFalse(result.networkActive)
        XCTAssertTrue(result.cosmeticActive)

        print("PASS: Incompatible network database rejected")
        print("PASS: Cosmetic protection retained")
    }

    @MainActor
    func testNativeFallback() async throws {

        let result = try ProtectedDatabase.prepare(
            """
            ||tracker.example^
            @@||tracker.example^$unsupported
            ##.generic-ad
            example.com##.specific-ad
            """,
            enableNetwork: true
        )

        let controller = WKUserContentController()
        let shield = PrivacyShield()

        defer { shield.disable() }

        let installed = try await shield.installPartitions(
            result.database.partitions,
            on: controller
        )

        XCTAssertEqual(installed, 2)
        XCTAssertEqual(shield.installedListCount, 2)
        XCTAssertFalse(result.networkActive)

        print("PASS: Native cosmetic fallback installed")
    }
}
