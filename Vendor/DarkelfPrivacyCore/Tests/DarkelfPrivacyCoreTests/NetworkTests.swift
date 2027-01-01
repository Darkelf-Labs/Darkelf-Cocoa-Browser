import XCTest
import WebKit
@testable import DarkelfPrivacyCore

final class NetworkTests: XCTestCase {

    @MainActor
    func testLiveNetworkBlocking() async throws {

        let configuration = WKWebViewConfiguration()
        configuration.websiteDataStore = .nonPersistent()

        let webView = WKWebView(
            frame: CGRect(x: 0, y: 0, width: 800, height: 600),
            configuration: configuration
        )

        defer { withExtendedLifetime(webView) {} }

        let shield = PrivacyShield()
        let compilation = Compiler.compile("||127.0.0.1^")

        XCTAssertEqual(compilation.rules.count, 1)
        XCTAssertEqual(compilation.skipped, 0)

        guard compilation.rules.count == 1 else {
            return
        }

        webView.loadHTMLString(
            "<html><body>DPC Test</body></html>",
            baseURL: URL(string: "http://127.0.0.1:18765/")
        )

        try await Task.sleep(nanoseconds: 2_000_000_000)

        let script = """
        return await new Promise(resolve => {
            const image = new Image();
            document.body.appendChild(image);
            image.onload = () => resolve("loaded");
            image.onerror = () => resolve("blocked");
            setTimeout(() => resolve("timeout"), 5000);
            image.src = "http://127.0.0.1:18765/pixel.gif?"
                + Math.random();
        });
        """

        let baseline = try await webView.callAsyncJavaScript(
            script,
            arguments: [:],
            in: nil,
            contentWorld: .page
        ) as? String

        print("BASELINE: \(baseline ?? "nil")")
        XCTAssertEqual(baseline, "loaded")

        try await shield.install(
            compilation,
            on: webView.configuration.userContentController
        )

        let protected = try await webView.callAsyncJavaScript(
            script,
            arguments: [:],
            in: nil,
            contentWorld: .page
        ) as? String

        print("PROTECTED: \(protected ?? "nil")")
        XCTAssertEqual(protected, "blocked")

        shield.disable()

        let restored = try await webView.callAsyncJavaScript(
            script,
            arguments: [:],
            in: nil,
            contentWorld: .page
        ) as? String

        print("RESTORED: \(restored ?? "nil")")
        XCTAssertEqual(restored, "loaded")
    }
}
