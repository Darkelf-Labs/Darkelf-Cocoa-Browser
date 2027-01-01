import XCTest
import WebKit
@testable import DarkelfPrivacyCore

final class WebKitTests: XCTestCase {

    @MainActor
    func testNativeWebKitInstallation() async throws {
        let compilation = Compiler.compile("""
        ||doubleclick.net^
        ||googlesyndication.com^
        ||google-analytics.com^$third-party
        ||facebook.net^$third-party
        @@||example.com^
        """)

        XCTAssertEqual(compilation.rules.count, 5)
        XCTAssertEqual(compilation.skipped, 0)

        let controller = WKUserContentController()
        let shield = PrivacyShield()

        let count = try await shield.install(
            compilation,
            on: controller
        )

        XCTAssertEqual(count, 5)

        shield.disable()

        print("DPC native WebKit compilation and installation: PASS")
    }
}
