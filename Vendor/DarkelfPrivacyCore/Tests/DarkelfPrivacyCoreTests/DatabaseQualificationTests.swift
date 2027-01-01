import Foundation
import XCTest
import WebKit
@testable import DarkelfPrivacyCore

final class DatabaseQualificationTests: XCTestCase {

    @MainActor
    func testFullDatabaseQualification() async throws {

        let root = URL(
            fileURLWithPath: FileManager.default.currentDirectoryPath
        )

        var inputs: [String] = []

        for name in ["easylist.txt", "easyprivacy.txt"] {

            let url = root
                .appendingPathComponent("Filters")
                .appendingPathComponent(name)

            let input = try String(
                contentsOf: url,
                encoding: .utf8
            )

            inputs.append(input)
        }

        let input = inputs.joined(separator: "\n")

        let audit = FilterCompatibility.audit(input)
        let result = UnifiedCompiler.compile(input)
        let gate = NetworkCompatibilityGate.evaluate(input)

        let partitions = try PartitionManager.partition(
            result.combined
        )

        print("\n===== DATABASE QUALIFICATION =====")
        print("Supported blocks:", audit.supportedBlocks)
        print("Supported exceptions:", audit.supportedExceptions)
        print("Unsupported blocks:", audit.unsupportedBlocks)
        print("Unsupported exceptions:", audit.unsupportedExceptions)
        print("Unique network rules:", result.network.rules.count)
        print("Cosmetic rules:", result.cosmetic.rules.count)
        print("Total rules:", result.totalRules)
        print("Native partitions:", partitions.count)
        print("Compatibility gate:", gate.approved)
        print("Gate reason:", gate.reason)

        XCTAssertGreaterThan(result.network.rules.count, 0)
        XCTAssertGreaterThan(result.cosmetic.rules.count, 0)

        for partition in partitions {
            XCTAssertLessThanOrEqual(
                partition.rules.count, 40_000
            )
        }

        let controller = WKUserContentController()
        let shield = PrivacyShield()

        defer { shield.disable() }

        let start = Date()

        let installed = try await shield.install(
            result.combined,
            on: controller
        )

        print("\n===== NATIVE WEBKIT =====")
        print("Installed rules:", installed)
        print("Installed lists:", shield.installedListCount)
        print("Installation seconds:", Date().timeIntervalSince(start))

        XCTAssertEqual(installed, result.totalRules)
        XCTAssertEqual(shield.installedListCount, partitions.count)
        XCTAssertTrue(shield.isEnabled)

        let cachedStart = Date()

        _ = try await shield.install(
            result.combined,
            on: controller
        )

        print("Reinstall seconds:",
              Date().timeIntervalSince(cachedStart))

        shield.disable()

        XCTAssertFalse(shield.isEnabled)
        XCTAssertEqual(shield.installedListCount, 0)

        print("PASS: Native database installation")
        print("PASS: Native database removal")

        if gate.approved {
            print("PARSER QUALIFICATION: PASS")
        } else {
            print("PARSER QUALIFICATION: NOT APPROVED")
        }
    }
}
