import Foundation
import XCTest
import WebKit
@testable import DarkelfPrivacyCore

final class UnifiedTests: XCTestCase {

    @MainActor
    func testLiveCosmeticProtection() async throws {

        let configuration = WKWebViewConfiguration()
        configuration.websiteDataStore = .nonPersistent()

        let webView = WKWebView(
            frame: CGRect(x: 0, y: 0, width: 800, height: 600),
            configuration: configuration
        )

        defer { withExtendedLifetime(webView) {} }

        let shield = PrivacyShield()

        let result = UnifiedCompiler.compile("""
        ||ads.example.com^
        ##.advertisement
        """)

        XCTAssertEqual(result.network.rules.count, 1)
        XCTAssertEqual(result.cosmetic.rules.count, 1)

        let html = """
        <html>
        <body>
            <div id="ad" class="advertisement">
                Advertisement
            </div>
            <div id="content">
                Legitimate page content
            </div>
        </body>
        </html>
        """

        func loadPage() async throws {
            webView.loadHTMLString(
                html,
                baseURL: URL(string: "https://example.com/")
            )

            for _ in 0..<100 {
                try await Task.sleep(nanoseconds: 50_000_000)

                if !webView.isLoading {
                    return
                }
            }

            throw NSError(
                domain: "DarkelfPageLoad",
                code: 1
            )
        }

        func display(_ id: String) async throws -> String {
            let result = try await webView.evaluateJavaScript(
                "getComputedStyle(document.getElementById('\(id)')).display"
            )

            return result as? String ?? "unknown"
        }

        try await loadPage()

        let baseline = try await display("ad")

        XCTAssertNotEqual(baseline, "none")

        let count = try await shield.install(
            result.combined,
            on: webView.configuration.userContentController
        )

        XCTAssertEqual(count, 2)
        XCTAssertEqual(shield.installedListCount, 2)

        try await loadPage()

        let protected = try await display("ad")
        let content = try await display("content")

        XCTAssertEqual(protected, "none")
        XCTAssertNotEqual(content, "none")

        shield.disable()

        try await loadPage()

        let restored = try await display("ad")

        XCTAssertNotEqual(restored, "none")

        print("BASELINE AD: \(baseline)")
        print("PROTECTED AD: \(protected)")
        print("LEGITIMATE CONTENT: \(content)")
        print("RESTORED AD: \(restored)")
        print("Unified native protection: PASS")
    }
}
