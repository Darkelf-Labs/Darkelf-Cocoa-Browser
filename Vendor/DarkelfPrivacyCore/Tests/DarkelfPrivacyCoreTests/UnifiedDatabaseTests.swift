import Foundation
import XCTest
import WebKit
@testable import DarkelfPrivacyCore

final class UnifiedDatabaseTests: XCTestCase {

    @MainActor
    func testUnifiedDatabase() async throws {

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

        let result = UnifiedCompiler.compile(source)

        let controller = WKUserContentController()
        let shield = PrivacyShield()

        print("\n===== DARKELF UNIFIED DATABASE =====")
        print("Network rules: \(result.network.rules.count)")
        print("Cosmetic rules: \(result.cosmetic.rules.count)")
        print("Total unique rules: \(result.totalRules)")

        let start = Date()

        let installed = try await shield.install(
            result.combined,
            on: controller
        )

        print("Installed rules: \(installed)")
        print("Native rule lists: \(shield.installedListCount)")
        print("Installation time: \(Date().timeIntervalSince(start))")

        XCTAssertEqual(installed, result.totalRules)
        XCTAssertTrue(shield.isEnabled)

        shield.disable()

        XCTAssertFalse(shield.isEnabled)

        print("Unified database installation: PASS")
    }
}
