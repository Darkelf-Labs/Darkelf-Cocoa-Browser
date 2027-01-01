import Foundation
import XCTest
import WebKit
@testable import DarkelfPrivacyCore

final class PathFilterTests: XCTestCase {

    func testPathMatching() throws {

        let result = Compiler.compile("""
        ||example.com/ads/
        ||example.org/tracking.js
        ||example.net/ads/*/banner.js
        """)

        XCTAssertEqual(result.rules.count, 3)
        XCTAssertEqual(result.skipped, 0)

        guard result.rules.count == 3 else {
            return
        }

        func matches(_ index: Int, _ url: String) -> Bool {
            url.range(
                of: result.rules[index].trigger.urlFilter,
                options: .regularExpression
            ) != nil
        }

        XCTAssertTrue(matches(
            0, "https://example.com/ads/banner.png"
        ))

        XCTAssertFalse(matches(
            0, "https://example.com/account/"
        ))

        XCTAssertFalse(matches(
            0, "https://fakeexample.com/ads/banner.png"
        ))

        XCTAssertTrue(matches(
            1, "https://example.org/tracking.js"
        ))

        XCTAssertFalse(matches(
            1, "https://example.org/trackingXjs"
        ))

        XCTAssertTrue(matches(
            2, "https://example.net/ads/123/banner.js"
        ))

        print("URL path matching: PASS")
        print("Wildcard matching: PASS")
        print("Domain boundary protection: PASS")
    }

    @MainActor
    func testNativePathRules() async throws {

        let compilation = Compiler.compile("""
        ||example.com/ads/
        ||example.com/tracking.js$script
        ||example.net/ads/*/banner.js$image
        @@||example.com/ads/essential.js
        """)

        XCTAssertEqual(compilation.rules.count, 4)
        XCTAssertEqual(compilation.skipped, 0)

        let controller = WKUserContentController()
        let shield = PrivacyShield()

        let count = try await shield.install(
            compilation,
            on: controller
        )

        XCTAssertEqual(count, 4)
        XCTAssertTrue(shield.isEnabled)

        shield.disable()

        print("Native URL path compilation: PASS")
        print("Native wildcard compilation: PASS")
    }
}
