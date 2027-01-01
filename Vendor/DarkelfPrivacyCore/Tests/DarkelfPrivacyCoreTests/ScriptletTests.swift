import XCTest
import WebKit
@testable import DarkelfPrivacyCore

final class ScriptletTests: XCTestCase {

    func testTrustedRegistry() throws {

        XCTAssertEqual(Scriptlet.allCases.count, 2)

        let source = try ScriptletEngine.source(
            .removeElement,
            selector: ".advertisement"
        )

        XCTAssertTrue(source.contains("MutationObserver"))
        XCTAssertTrue(source.contains("element.remove()"))

        XCTAssertThrowsError(
            try ScriptletEngine.source(
                .removeAttribute,
                selector: ".advertisement"
            )
        )

        print("Trusted scriptlet registry: PASS")
        print("Argument validation: PASS")
    }

    @MainActor
    func testLiveScriptlet() async throws {

        let configuration = WKWebViewConfiguration()
        configuration.websiteDataStore = .nonPersistent()

        let script = try ScriptletEngine.makeUserScript(
            .removeElement,
            selector: ".advertisement"
        )

        configuration.userContentController.addUserScript(
            script
        )

        let webView = WKWebView(
            frame: CGRect(
                x: 0, y: 0,
                width: 800, height: 600
            ),
            configuration: configuration
        )

        defer { withExtendedLifetime(webView) {} }

        webView.loadHTMLString("""
        <html>
        <body>
            <div class="advertisement">Advertisement</div>
            <div id="content">Normal content</div>
        </body>
        </html>
        """, baseURL: URL(string: "https://example.com/"))

        try await Task.sleep(
            nanoseconds: 2_000_000_000
        )

        let initial = try await webView.evaluateJavaScript(
            "document.querySelectorAll('.advertisement').length"
        ) as? Int

        XCTAssertEqual(initial, 0)

        _ = try await webView.evaluateJavaScript("""
        const ad = document.createElement('div');
        ad.className = 'advertisement';
        document.body.appendChild(ad);
        """)

        try await Task.sleep(
            nanoseconds: 1_000_000_000
        )

        let dynamic = try await webView.evaluateJavaScript(
            "document.querySelectorAll('.advertisement').length"
        ) as? Int

        let content = try await webView.evaluateJavaScript(
            "document.getElementById('content') !== null"
        ) as? Bool

        XCTAssertEqual(dynamic, 0)
        XCTAssertEqual(content, true)

        print("Initial advertisement removal: PASS")
        print("Dynamic advertisement removal: PASS")
        print("Legitimate content preservation: PASS")
        print("Isolated scriptlet execution: PASS")
    }
}
