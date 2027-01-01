import Foundation
import XCTest
import WebKit
@testable import DarkelfPrivacyCore

final class ControllerTests: XCTestCase {

    @MainActor
    func testControllerIntegration() async throws {

        let directory = FileManager.default
            .temporaryDirectory
            .appendingPathComponent(UUID().uuidString)

        defer {
            try? FileManager.default.removeItem(at: directory)
        }

        let privacy = try DarkelfPrivacyController(
            directory: directory
        )

        try privacy.initialize(bundledFilters: """
        ||ads.example.com^
        ||tracker.example.com^
        ##.advertisement
        """, enableNetwork: true)

        XCTAssertTrue(privacy.status().ready)
        XCTAssertEqual(privacy.status().totalRules, 3)

        let first = WKUserContentController()
        let second = WKUserContentController()

        let firstURL = URL(string: "https://example.com/")!
        let secondURL = URL(string: "https://other.com/")!

        let a = try await privacy.attach(
            to: first,
            for: firstURL
        )

        let b = try await privacy.attach(
            to: second,
            for: secondURL
        )

        XCTAssertEqual(a, 3)
        XCTAssertEqual(b, 3)

        try await privacy.setSiteProtection(
            false,
            for: "example.com"
        )

        let disabled = try await privacy.attach(
            to: first,
            for: firstURL
        )

        let unaffected = try await privacy.attach(
            to: second,
            for: secondURL
        )

        XCTAssertEqual(disabled, 0)
        XCTAssertEqual(unaffected, 3)

        try await privacy.setSiteProtection(
            true,
            for: "example.com"
        )

        let tracking = URL(
            string: "https://example.com/?utm_source=test&id=123"
        )!

        let cleaned = try await privacy.sanitize(tracking)

        XCTAssertEqual(
            cleaned.absoluteString,
            "https://example.com/?id=123"
        )

        await privacy.shutdown()

        XCTAssertEqual(
            privacy.status().attachedControllers,
            0
        )

        print("Unified controller integration: PASS")
        print("Multi-tab isolation: PASS")
        print("Per-site protection: PASS")
        print("URL sanitization: PASS")
        print("Controller shutdown: PASS")
    }
}
