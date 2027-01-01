import XCTest
@testable import DarkelfPrivacyCore

final class CompatibilityGateTests: XCTestCase {

    func testCompatibleDatabase() {

        let result = NetworkCompatibilityGate.evaluate("""
        ||tracker.example^
        @@||tracker.example/legitimate
        """)

        XCTAssertTrue(result.approved)
        XCTAssertEqual(result.compilation.rules.count, 2)

        print("PASS: Compatible database accepted")
    }

    func testUnsupportedException() {

        let result = NetworkCompatibilityGate.evaluate("""
        ||tracker.example^
        @@||tracker.example^$unsupported
        """)

        XCTAssertFalse(result.approved)
        XCTAssertTrue(result.compilation.rules.isEmpty)

        print("PASS: Incomplete exception handling rejected")
    }

    func testEmptyDatabase() {

        let result = NetworkCompatibilityGate.evaluate(
            "! Empty database"
        )

        XCTAssertFalse(result.approved)

        print("PASS: Empty database rejected")
    }

    func testUnsupportedBlockingRule() {

        let result = NetworkCompatibilityGate.evaluate("""
        ||tracker.example^
        ||other.example^$unsupported
        """)

        XCTAssertTrue(result.approved)
        XCTAssertEqual(result.compilation.rules.count, 1)

        print("PASS: Unsupported blocking rule omitted")
    }
}
