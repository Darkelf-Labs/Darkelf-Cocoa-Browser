import XCTest
import Foundation
@testable import DarkelfPrivacyCore

final class CompatibilityTests: XCTestCase {

    func testExceptionAudit() {

        let input = """
        ||tracker.example^
        @@||tracker.example/legitimate
        @@||tracker.example^$unsupported
        ||tracker.example^$unsupported
        example.com##.advertisement
        """

        let report = FilterCompatibility.audit(input)

        XCTAssertEqual(report.supportedBlocks, 1)
        XCTAssertEqual(report.supportedExceptions, 1)
        XCTAssertEqual(report.unsupportedBlocks, 1)
        XCTAssertEqual(report.unsupportedExceptions, 1)
        XCTAssertTrue(report.requiresReview)

        print("PASS: Unsupported exceptions detected")
    }

    func testFullDatabaseAudit() throws {

        let root = URL(
            fileURLWithPath: FileManager.default.currentDirectoryPath
        )

        for name in ["easylist.txt", "easyprivacy.txt"] {

            let url = root
                .appendingPathComponent("Filters")
                .appendingPathComponent(name)

            let input = try String(
                contentsOf: url,
                encoding: .utf8
            )

            let report = FilterCompatibility.audit(input)

            print("\n===== \(name) =====")
            print("Supported blocks:", report.supportedBlocks)
            print("Supported exceptions:", report.supportedExceptions)
            print("Unsupported blocks:", report.unsupportedBlocks)
            print("Unsupported exceptions:", report.unsupportedExceptions)
            print("Requires review:", report.requiresReview)

            print("\nModifiers on rejected rules:")

            for (name, count) in report.unsupportedModifiers
                .sorted(by: { $0.value > $1.value })
                .prefix(20) {

                print("  \(name): \(count)")
            }

            XCTAssertGreaterThan(report.supportedBlocks, 0)
        }
    }
}
