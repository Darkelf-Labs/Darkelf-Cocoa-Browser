import Foundation
import XCTest
import WebKit
@testable import DarkelfPrivacyCore

final class AnchorTests: XCTestCase {

    func testTerminalAnchor() throws {

        let result = Compiler.compile("""
        @@||example.com/assets/*.js|$script
        """)

        XCTAssertEqual(result.rules.count, 1)

        let pattern = try XCTUnwrap(
            result.rules.first?.trigger.urlFilter
        )

        let regex = try NSRegularExpression(pattern: pattern)

        func matches(_ url: String) -> Bool {
            regex.firstMatch(
                in: url,
                range: NSRange(url.startIndex..., in: url)
            ) != nil
        }

        XCTAssertTrue(
            matches("https://example.com/assets/player.js")
        )

        XCTAssertTrue(
            matches("https://example.com:8443/assets/player.js")
        )

        XCTAssertFalse(
            matches("https://example.com/assets/player.js?x=1")
        )

        XCTAssertFalse(
            matches("https://example.com/assets/player.jsx")
        )

        print("PASS: Terminal URL boundaries")
    }

    @MainActor
    func testNativeTerminalAnchor() async throws {

        let compilation = Compiler.compile("""
        ||example.com^
        @@||example.com/assets/*.js|$script
        """)

        XCTAssertEqual(compilation.rules.count, 2)

        let controller = WKUserContentController()
        let shield = PrivacyShield()

        defer { shield.disable() }

        let count = try await shield.install(
            compilation,
            on: controller
        )

        XCTAssertEqual(count, 2)

        print("PASS: Native WebKit terminal anchors")
    }
}
