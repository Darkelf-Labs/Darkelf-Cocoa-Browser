import Foundation
import XCTest
import WebKit
@testable import DarkelfPrivacyCore

final class LiveRegressionTests: XCTestCase {

    @MainActor
    private func probe(
        _ web: WKWebView,
        path: String
    ) async throws -> String {

        let url = "http://127.0.0.1:18766/\(path)?id=\(UUID())"

        let result = try await web.callAsyncJavaScript(
            """
            return await new Promise(resolve => {
                const image = new Image();
                image.onload = () => resolve("loaded");
                image.onerror = () => resolve("blocked");
                setTimeout(() => resolve("timeout"), 5000);
                image.src = target;
                document.body.appendChild(image);
            });
            """,
            arguments: ["target": url],
            in: nil,
            contentWorld: .page
        )

        return result as? String ?? "unknown"
    }

    @MainActor
    func testNetworkExceptionBehavior() async throws {

        let config = WKWebViewConfiguration()
        config.websiteDataStore = .nonPersistent()

        let web = WKWebView(
            frame: CGRect(x: 0, y: 0, width: 800, height: 600),
            configuration: config
        )

        defer { web.stopLoading() }

        web.loadHTMLString(
            "<html><body>Regression test</body></html>",
            baseURL: URL(string: "http://127.0.0.1:18766/")
        )

        try await Task.sleep(nanoseconds: 2_000_000_000)

        let baseline = try await probe(web, path: "pixel.gif")
        XCTAssertEqual(baseline, "loaded")
        guard baseline == "loaded" else { return }

        let compilation = Compiler.compile("""
        ||127.0.0.1^
        @@||127.0.0.1/allowed.gif
        """)

        XCTAssertEqual(compilation.rules.count, 2)

        let shield = PrivacyShield()
        defer { shield.disable() }

        _ = try await shield.install(
            compilation,
            on: config.userContentController
        )

        let blocked = try await probe(web, path: "pixel.gif")
        let allowed = try await probe(web, path: "allowed.gif")

        XCTAssertEqual(blocked, "blocked")
        XCTAssertEqual(allowed, "loaded")

        shield.disable()

        let restored = try await probe(web, path: "pixel.gif")
        XCTAssertEqual(restored, "loaded")

        print("BASELINE:", baseline)
        print("BLOCKED:", blocked)
        print("EXCEPTION:", allowed)
        print("RESTORED:", restored)
    }

    func testPartitionExceptions() throws {

        let compilation = Compiler.compile("""
        ||tracker-one.example^
        ||tracker-two.example^
        ||tracker-three.example^
        ||tracker-four.example^
        @@||tracker-one.example/allowed
        """)

        let partitions = try PartitionManager.partition(
            compilation,
            limit: 3
        )

        XCTAssertEqual(partitions.count, 2)

        for partition in partitions {
            XCTAssertEqual(
                partition.rules.last?.action.type,
                "ignore-previous-rules"
            )

            XCTAssertLessThanOrEqual(
                partition.rules.count, 3
            )
        }

        print("PASS: Exception replicated across partitions")
    }

    func testDomainBoundaries() throws {

        let result = Compiler.compile("||tracker.example^")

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

        XCTAssertTrue(matches("https://tracker.example/"))
        XCTAssertTrue(matches("https://sub.tracker.example/"))

        XCTAssertFalse(matches("https://nottracker.example/"))
        XCTAssertFalse(matches("https://tracker.example.org/"))
        XCTAssertFalse(matches("https://legitimate.example/"))

        print("PASS: Network hostname boundaries")
    }
}
