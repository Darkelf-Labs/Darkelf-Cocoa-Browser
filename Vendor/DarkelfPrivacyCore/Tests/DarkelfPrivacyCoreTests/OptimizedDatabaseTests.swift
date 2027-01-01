import Foundation
import XCTest
import WebKit
@testable import DarkelfPrivacyCore

final class OptimizedDatabaseTests: XCTestCase {

    func testSafeDefault() throws {

        let input = """
        ||tracker.example^
        ##.generic-ad
        example.com##.specific-ad
        @@||example.com^$generichide
        """

        let database = try OptimizedDatabase.compile(input)

        XCTAssertTrue(database.network.isEmpty)
        XCTAssertEqual(database.cosmetic.count, 2)

        print("PASS: Network filtering disabled by default")
    }

    @MainActor
    func testNativeOptimizedDatabase() async throws {

        let root = URL(
            fileURLWithPath: FileManager.default.currentDirectoryPath
        )

        var inputs: [String] = []

        for name in ["easylist.txt", "easyprivacy.txt"] {

            inputs.append(
                try String(
                    contentsOf: root
                        .appendingPathComponent("Filters")
                        .appendingPathComponent(name),
                    encoding: .utf8
                )
            )
        }

        let input = inputs.joined(separator: "\n")

        // Experimental full-database installation.
        let database = try OptimizedDatabase.compile(
            input,
            includeNetwork: true
        )

        let controller = WKUserContentController()
        let shield = PrivacyShield()

        defer { shield.disable() }

        let start = Date()

        let installed = try await shield.installPartitions(
            database.partitions,
            on: controller
        )

        XCTAssertEqual(
            installed,
            database.installedRuleCount
        )

        XCTAssertEqual(
            shield.installedListCount,
            database.partitionCount
        )

        print("\n===== OPTIMIZED NATIVE DATABASE =====")
        print("Network partitions:", database.network.count)
        print("Cosmetic partitions:", database.cosmetic.count)
        print("Total partitions:", database.partitionCount)
        print("Physical installed rules:", installed)
        print("Installation seconds:", Date().timeIntervalSince(start))

        let bytes = try database.partitions.reduce(0) {
            $0 + (try $1.json().utf8.count)
        }

        print("Total serialized bytes:", bytes)

        shield.disable()

        XCTAssertFalse(shield.isEnabled)
        XCTAssertEqual(shield.installedListCount, 0)

        print("PASS: Optimized native installation")
        print("PASS: Optimized native removal")
    }
}
