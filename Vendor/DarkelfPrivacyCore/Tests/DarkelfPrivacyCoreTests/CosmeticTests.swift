import Foundation
import XCTest
import WebKit
@testable import DarkelfPrivacyCore

final class CosmeticTests: XCTestCase {

    @MainActor
    func testNativeCosmeticRules() async throws {

        let result = CosmeticCompiler.compile("""
        ##.advertisement
        ###banner-ad
        example.com##.sponsored
        example.org##.promoted
        ##.protected-element
        example.com#@#.protected-element
        """)

        XCTAssertEqual(result.rules.count, 4)

        let json = try result.json()

        let list: WKContentRuleList =
            try await withCheckedThrowingContinuation {
                continuation in

                WKContentRuleListStore.default()
                    .compileContentRuleList(
                        forIdentifier: "darkelf-cosmetic-test",
                        encodedContentRuleList: json
                    ) { list, error in

                        if let error = error {
                            continuation.resume(throwing: error)
                        } else if let list = list {
                            continuation.resume(returning: list)
                        } else {
                            continuation.resume(
                                throwing: NSError(
                                    domain: "DarkelfCosmetic",
                                    code: 1
                                )
                            )
                        }
                    }
            }

        let controller = WKUserContentController()
        controller.add(list)

        print("Native CSS compilation: PASS")
        print("Native cosmetic installation: PASS")
        print("Conservative exception handling: PASS")

        controller.remove(list)
    }

    func testEasyListCosmeticAudit() throws {

        let root = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .deletingLastPathComponent()

        let file = root.appendingPathComponent(
            "Filters/easylist.txt"
        )

        let source = try String(
            contentsOf: file,
            encoding: .utf8
        )

        let result = CosmeticCompiler.compile(source)

        print("\n===== DARKELF COSMETIC AUDIT =====")
        print("Compiled cosmetic rules: \(result.rules.count)")
        print("Skipped cosmetic rules: \(result.skipped)")
        print("JSON bytes: \(try result.json().utf8.count)")

        XCTAssertGreaterThan(result.rules.count, 0)
    }
}
