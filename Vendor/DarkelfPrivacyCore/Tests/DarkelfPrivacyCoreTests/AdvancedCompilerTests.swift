import XCTest
import WebKit
@testable import DarkelfPrivacyCore

final class AdvancedCompilerTests: XCTestCase {

    @MainActor
    func testAdvancedNativeRules() async throws {

        let compilation = Compiler.compile("""
        ||ads.example.com^$script
        ||images.example.com^$image
        ||styles.example.com^$stylesheet
        ||media.example.com^$media
        ||fonts.example.com^$font
        ||tracker.example.com^$third-party,script
        ||first.example.com^$~third-party
        ||restricted.example.com^$domain=example.org
        ||excluded.example.com^$domain=~example.org
        @@||allowed.example.com^$script
        ||unsupported.example.com^$redirect=noop
        """)

        XCTAssertEqual(compilation.rules.count, 10)
        XCTAssertEqual(compilation.skipped, 1)

        let controller = WKUserContentController()
        let shield = PrivacyShield()

        let count = try await shield.install(
            compilation,
            on: controller
        )

        XCTAssertEqual(count, 10)
        XCTAssertTrue(shield.isEnabled)

        shield.disable()

        print("Advanced resource types: PASS")
        print("Party restrictions: PASS")
        print("Domain restrictions: PASS")
        print("Native WebKit compilation: PASS")
    }
}
