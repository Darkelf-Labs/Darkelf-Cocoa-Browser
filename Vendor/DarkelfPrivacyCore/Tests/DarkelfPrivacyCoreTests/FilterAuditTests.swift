import Foundation
import XCTest
@testable import DarkelfPrivacyCore

final class FilterAuditTests: XCTestCase {

    func testFilterDatabaseAudit() throws {

        let root = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .deletingLastPathComponent()

        let filters = root.appendingPathComponent("Filters")

        var combined = ""

        for name in ["easylist.txt", "easyprivacy.txt"] {

            let file = filters.appendingPathComponent(name)

            guard FileManager.default.fileExists(
                atPath: file.path
            ) else {
                throw XCTSkip("Missing filter database: \(name)")
            }

            let source = try String(
                contentsOf: file,
                encoding: .utf8
            )

            let result = Compiler.compile(source)

            let blocks = result.rules.filter {
                $0.action.type == "block"
            }.count

            let exceptions = result.rules.filter {
                $0.action.type == "ignore-previous-rules"
            }.count

            let json = try result.json()

            print("\n===== \(name.uppercased()) =====")
            print("Compiled rules: \(result.rules.count)")
            print("Blocking rules: \(blocks)")
            print("Exception rules: \(exceptions)")
            print("Skipped filters: \(result.skipped)")
            print("JSON bytes: \(json.utf8.count)")

            XCTAssertGreaterThan(blocks, 0)

            combined += source + "\n"
        }

        let merged = Compiler.compile(combined)

        print("\n===== COMBINED DARKELF DATABASE =====")
        print("Unique compiled rules: \(merged.rules.count)")
        print("Skipped filters: \(merged.skipped)")
        print("JSON bytes: \(try merged.json().utf8.count)")
        print("Exceeds DPC limit: \(merged.rules.count > 50000)")

        XCTAssertGreaterThan(merged.rules.count, 0)
    }
}
