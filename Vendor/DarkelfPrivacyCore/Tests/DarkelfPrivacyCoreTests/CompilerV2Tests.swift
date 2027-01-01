import XCTest
import WebKit
@testable import DarkelfPrivacyCore

final class CompilerV2Tests: XCTestCase {

    func testDomainScope() {
        let result = Compiler.compile(
            "||tracker.example^$domain=example.com"
        )

        XCTAssertEqual(result.rules.count, 1)

        XCTAssertEqual(
            Set(result.rules.first?.trigger.ifDomain ?? []),
            Set(["example.com", "*.example.com"])
        )
    }

    func testResourceMapping() {
        let result = Compiler.compile("""
        ||tracker.example^$xmlhttprequest
        ||frame.example^$subdocument
        """)

        XCTAssertEqual(result.rules.count, 2)
    }

    func testCosmeticSeparation() {
        let result = Compiler.compile("""
        example.com##.advertisement
        example.com#@#.content
        ||tracker.example^
        """)

        XCTAssertEqual(result.rules.count, 1)
        XCTAssertEqual(result.skipped, 2)
    }

    @MainActor
    func testNativeCompilation() async throws {
        let result = Compiler.compile("""
        ||tracker.example^$xmlhttprequest
        ||frame.example^$subdocument
        ||metrics.example^$domain=example.com
        @@||tracker.example/legitimate$xmlhttprequest
        """)

        XCTAssertEqual(result.rules.count, 4)

        let controller = WKUserContentController()
        let shield = PrivacyShield()

        let count = try await shield.install(
            result,
            on: controller
        )

        XCTAssertEqual(count, 4)
        XCTAssertTrue(shield.isEnabled)

        shield.disable()
        XCTAssertFalse(shield.isEnabled)
    }
}
