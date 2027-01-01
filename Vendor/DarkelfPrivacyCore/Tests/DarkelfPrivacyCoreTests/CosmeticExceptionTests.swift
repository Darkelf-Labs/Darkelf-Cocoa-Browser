import Foundation
import XCTest
import WebKit
@testable import DarkelfPrivacyCore

final class CosmeticExceptionTests: XCTestCase {

    func testExceptionParsing() {

        let result = CosmeticExceptionEngine.compile("""
        @@||example.com^$generichide
        @@||example.org^$generichide
        @@||example.net/path$generichide
        """)

        XCTAssertEqual(result.supported, 2)
        XCTAssertEqual(result.unsupported, 1)

        XCTAssertEqual(
            result.domains,
            ["example.com", "example.org"]
        )

        print("PASS: Generic cosmetic exception parsing")
    }

    func testGenericAndSpecificRules() {

        let input = """
        ##.generic-ad
        example.com##.specific-ad
        @@||example.com^$generichide
        """

        let cosmetic = CosmeticCompiler.compile(input)
        let exceptions = CosmeticExceptionEngine.compile(input)

        let result = CosmeticExceptionEngine.apply(
            exceptions,
            to: cosmetic
        )

        XCTAssertEqual(result.rules.count, 2)

        let generic = result.rules.first {
            $0.action.selector == ".generic-ad"
        }

        let specific = result.rules.first {
            $0.action.selector == ".specific-ad"
        }

        XCTAssertNotNil(generic)
        XCTAssertNotNil(specific)

        XCTAssertEqual(
            Set(generic?.trigger.unlessDomain ?? []),
            Set(["example.com", "*.example.com"])
        )

        XCTAssertNil(specific?.trigger.unlessDomain)

        print("PASS: Generic cosmetic exceptions")
        print("PASS: Domain-specific cosmetics preserved")
    }

    @MainActor
    func testNativeCosmeticExceptions() async throws {

        let input = """
        ##.generic-ad
        example.com##.specific-ad
        @@||example.com^$generichide
        """

        let compilation = CosmeticExceptionEngine.apply(
            CosmeticExceptionEngine.compile(input),
            to: CosmeticCompiler.compile(input)
        )

        let controller = WKUserContentController()
        let shield = PrivacyShield()

        defer { shield.disable() }

        let installed = try await shield.install(
            compilation,
            on: controller
        )

        XCTAssertEqual(installed, 2)

        print("PASS: Native WebKit cosmetic exceptions")
    }

    func testFullDatabaseAudit() throws {

        let root = URL(
            fileURLWithPath: FileManager.default.currentDirectoryPath
        )

        for name in ["easylist.txt", "easyprivacy.txt"] {

            let input = try String(
                contentsOf: root
                    .appendingPathComponent("Filters")
                    .appendingPathComponent(name),
                encoding: .utf8
            )

            let result = CosmeticExceptionEngine.compile(input)

            print("\n===== \(name) =====")
            print("Supported generichide:", result.supported)
            print("Unsupported generichide:", result.unsupported)
            print("Unique exception domains:", result.domains.count)
        }
    }
}
