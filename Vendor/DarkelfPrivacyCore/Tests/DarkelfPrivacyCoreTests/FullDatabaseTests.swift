import Foundation
import XCTest
import WebKit
@testable import DarkelfPrivacyCore

final class FullDatabaseTests: XCTestCase {

    @MainActor
    func testFullNativeDatabase() async throws {

        let root = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .deletingLastPathComponent()

        let filters = root.appendingPathComponent("Filters")

        var source = ""

        for name in ["easylist.txt", "easyprivacy.txt"] {

            source += try String(
                contentsOf: filters.appendingPathComponent(name),
                encoding: .utf8
            ) + "\n"
        }

        let compilation = Compiler.compile(source)

        let controller = WKUserContentController()
        let shield = PrivacyShield()

        print("\n===== DARKELF NATIVE DATABASE =====")
        print("Unique rules: \(compilation.rules.count)")
        print("Skipped: \(compilation.skipped)")

        let start = Date()

        let count = try await shield.install(
            compilation,
            on: controller
        )

        let elapsed = Date().timeIntervalSince(start)

        print("Installed rules: \(count)")
        print("Native rule lists: \(shield.installedListCount)")
        print("Protection enabled: \(shield.isEnabled)")
        print("Installation time: \(elapsed) seconds")

        XCTAssertEqual(count, compilation.rules.count)
        XCTAssertEqual(shield.installedListCount, 3)
        XCTAssertTrue(shield.isEnabled)

        let cachedStart = Date()

        try await shield.install(
            compilation,
            on: controller
        )

        print("Cached installation time: \(Date().timeIntervalSince(cachedStart)) seconds")

        XCTAssertEqual(shield.installedListCount, 3)

        shield.disable()

        XCTAssertFalse(shield.isEnabled)
        XCTAssertEqual(shield.installedListCount, 0)
        XCTAssertEqual(shield.installedRuleCount, 0)

        print("Full native database installation: PASS")
        print("Cached installation: PASS")
        print("Protection removal: PASS")
    }
}
