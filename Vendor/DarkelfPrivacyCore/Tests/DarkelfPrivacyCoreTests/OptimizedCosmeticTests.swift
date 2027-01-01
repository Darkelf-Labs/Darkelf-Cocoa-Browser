import Foundation
import XCTest
import WebKit
@testable import DarkelfPrivacyCore

final class OptimizedCosmeticTests: XCTestCase {

    @MainActor
    func testIndependentCosmeticLists() async throws {

        let genericJSON = """
        [
          {
            "trigger": {
              "url-filter": ".*"
            },
            "action": {
              "type": "css-display-none",
              "selector": ".generic-ad"
            }
          },
          {
            "trigger": {
              "url-filter": ".*",
              "if-domain": ["example.com", "*example.com"]
            },
            "action": {
              "type": "ignore-previous-rules"
            }
          }
        ]
        """

        let specificJSON = """
        [
          {
            "trigger": {
              "url-filter": ".*",
              "if-domain": ["example.com", "*example.com"]
            },
            "action": {
              "type": "css-display-none",
              "selector": ".specific-ad"
            }
          }
        ]
        """

        let store = WKContentRuleListStore.default()!

        func compile(
            _ json: String
        ) async throws -> WKContentRuleList {

            try await withCheckedThrowingContinuation {
                (continuation:
                    CheckedContinuation<WKContentRuleList, Error>) in

                store.compileContentRuleList(
                    forIdentifier: "dpc-optimization-\(UUID())",
                    encodedContentRuleList: json
                ) { list, error in

                    if let error = error {
                        continuation.resume(throwing: error)
                    } else if let list = list {
                        continuation.resume(returning: list)
                    } else {
                        continuation.resume(
                            throwing: NSError(
                                domain: "DPCRegression",
                                code: 1
                            )
                        )
                    }
                }
            }
        }

        let generic = try await compile(genericJSON)
        let specific = try await compile(specificJSON)

        let cases: [(String, [String])] = [
            ("example.com", ["block", "none", "block"]),
            ("sub.example.com", ["block", "none", "block"]),
            ("unrelated.org", ["none", "block", "block"]),
            ("notexample.com", ["none", "block", "block"])
        ]

        for (host, expected) in cases {

            let config = WKWebViewConfiguration()
            config.websiteDataStore = .nonPersistent()

            config.userContentController.add(generic)
            config.userContentController.add(specific)

            let web = WKWebView(
                frame: CGRect(
                    x: 0, y: 0,
                    width: 800, height: 600
                ),
                configuration: config
            )

            defer { web.stopLoading() }

            web.loadHTMLString(
                """
                <html><body>
                <div id="generic" class="generic-ad">Generic</div>
                <div id="specific" class="specific-ad">Specific</div>
                <div id="legitimate">Legitimate</div>
                </body></html>
                """,
                baseURL: URL(string: "https://\(host)/")
            )

            try await Task.sleep(
                nanoseconds: 2_000_000_000
            )

            let result = try await web.callAsyncJavaScript(
                """
                return ["generic", "specific", "legitimate"]
                    .map(id => getComputedStyle(
                        document.getElementById(id)
                    ).display);
                """,
                arguments: [:],
                in: nil,
                contentWorld: .page
            )

            let actual = try XCTUnwrap(result as? [String])

            print("HOST:", host)
            print("ACTUAL:", actual)
            print("EXPECTED:", expected)

            XCTAssertEqual(
                actual,
                expected,
                "Unexpected behavior on \(host)"
            )
        }
    }
}
