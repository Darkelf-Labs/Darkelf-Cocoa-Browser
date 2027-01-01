import Foundation
import XCTest
import WebKit
@testable import DarkelfPrivacyCore

final class LiveCosmeticExceptionTests: XCTestCase {

    @MainActor
    private func inspect(
        host: String,
        compilation: Compilation
    ) async throws -> [String] {

        let config = WKWebViewConfiguration()
        config.websiteDataStore = .nonPersistent()

        let shield = PrivacyShield()

        _ = try await shield.install(
            compilation,
            on: config.userContentController
        )

        let web = WKWebView(
            frame: CGRect(x: 0, y: 0, width: 800, height: 600),
            configuration: config
        )

        defer {
            web.stopLoading()
            shield.disable()
        }

        web.loadHTMLString(
            """
            <html>
            <body>
                <div id="generic" class="generic-ad">
                    Generic advertisement
                </div>
                <div id="specific" class="specific-ad">
                    Domain-specific advertisement
                </div>
                <div id="legitimate">
                    Legitimate content
                </div>
            </body>
            </html>
            """,
            baseURL: URL(string: "https://\(host)/")
        )

        try await Task.sleep(nanoseconds: 2_000_000_000)

        let result = try await web.callAsyncJavaScript(
            """
            return ["generic", "specific", "legitimate"].map(
                id => getComputedStyle(
                    document.getElementById(id)
                ).display
            );
            """,
            arguments: [:],
            in: nil,
            contentWorld: .page
        )

        return try XCTUnwrap(result as? [String])
    }

    @MainActor
    func testLiveGenericExceptions() async throws {

        let input = """
        ##.generic-ad
        example.com##.specific-ad
        @@||example.com^$generichide
        """

        let compilation = UnifiedCompiler.compile(input).cosmetic

        let cases: [(String, [String])] = [
            ("example.com", ["block", "none", "block"]),
            ("sub.example.com", ["block", "none", "block"]),
            ("unrelated.org", ["none", "block", "block"]),
            ("notexample.com", ["none", "block", "block"])
        ]

        for (host, expected) in cases {

            let actual = try await inspect(
                host: host,
                compilation: compilation
            )

            print("\nHOST:", host)
            print("GENERIC:", actual[0])
            print("SPECIFIC:", actual[1])
            print("LEGITIMATE:", actual[2])

            XCTAssertEqual(
                actual,
                expected,
                "Unexpected cosmetic behavior on \(host)"
            )
        }
    }
}
