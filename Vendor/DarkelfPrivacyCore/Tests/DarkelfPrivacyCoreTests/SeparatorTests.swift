import Foundation
import XCTest
import WebKit
@testable import DarkelfPrivacyCore

final class SeparatorTests: XCTestCase {

    func testSeparatorWildcard() throws {

        let compilation = Compiler.compile("""
        @@||example.com^*/assets/player.js$script
        """)

        XCTAssertEqual(compilation.rules.count, 1)

        let pattern = try XCTUnwrap(
            compilation.rules.first?.trigger.urlFilter
        )

        let regex = try NSRegularExpression(pattern: pattern)

        func matches(_ url: String) -> Bool {
            regex.firstMatch(
                in: url,
                range: NSRange(url.startIndex..., in: url)
            ) != nil
        }

        XCTAssertTrue(matches(
            "https://example.com/media/assets/player.js"
        ))

        XCTAssertTrue(matches(
            "https://example.com:8443/media/assets/player.js"
        ))

        XCTAssertFalse(matches(
            "https://example.com.evil.org/assets/player.js"
        ))

        XCTAssertFalse(matches(
            "https://notexample.com/assets/player.js"
        ))

        print("PASS: Separator and wildcard matching")
        print("PASS: Hostname boundary preservation")
    }

    @MainActor
    func testNativeSeparatorRules() async throws {

        let compilation = Compiler.compile("""
        ||example.com^
        @@||example.com^*/assets/player.js$script
        @@||example.com/images/banner.png^$image
        """)

        XCTAssertEqual(compilation.rules.count, 3)

        let controller = WKUserContentController()
        let shield = PrivacyShield()

        defer { shield.disable() }

        let installed = try await shield.install(
            compilation,
            on: controller
        )

        XCTAssertEqual(installed, 3)

        print("PASS: Native WebKit separator compilation")
    }
}
