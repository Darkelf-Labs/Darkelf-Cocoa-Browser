import Foundation
import XCTest
import WebKit
@testable import DarkelfPrivacyCore

final class OptimizedUpdateTests: XCTestCase {

    @MainActor
    func testLiveOptimizedUpdate() async throws {

        guard ProcessInfo.processInfo.environment[
            "DPC_LIVE_UPDATES"
        ] == "1" else {
            throw XCTSkip("Live updates disabled")
        }

        let directory = FileManager.default
            .temporaryDirectory
            .appendingPathComponent(UUID().uuidString)

        defer {
            try? FileManager.default.removeItem(at: directory)
        }

        let privacy = try DarkelfPrivacyController(
            directory: directory
        )

        try privacy.initialize(
            bundledFilters: "##.advertisement"
        )

        let controller = WKUserContentController()

        let url = URL(string: "https://example.com/")!

        let initial = try await privacy.attach(
            to: controller,
            for: url
        )

        XCTAssertEqual(initial, 1)

        let start = Date()

        let snapshot = try await privacy.updateFilters()

        let updateTime = Date().timeIntervalSince(start)

        let status = privacy.status()

        XCTAssertTrue(status.ready)
        XCTAssertEqual(status.networkRules, 0)
        XCTAssertGreaterThan(status.cosmeticRules, 1000)

        let installed = try await privacy.attach(
            to: controller,
            for: url
        )

        XCTAssertEqual(installed, status.totalRules)

        print("\n===== LIVE OPTIMIZED UPDATE =====")
        print("Database version:", snapshot.version)
        print("Available network rules:", snapshot.networkRules)
        print("Available cosmetic rules:", snapshot.cosmeticRules)
        print("Active network rules:", status.networkRules)
        print("Active cosmetic rules:", status.cosmeticRules)
        print("Physical installed rules:", installed)
        print("Update seconds:", updateTime)

        for (filename, checksum) in snapshot.checksums.sorted(
            by: { $0.key < $1.key }
        ) {
            print("SHA-256 \(filename):", checksum)
        }

        await privacy.shutdown()

        // Simulate a fresh browser session.
        let restored = try DarkelfPrivacyController(
            directory: directory
        )

        try restored.initialize()

        XCTAssertTrue(restored.status().ready)
        XCTAssertEqual(
            restored.status().cosmeticRules,
            status.cosmeticRules
        )

        let restoredController = WKUserContentController()

        let restoredCount = try await restored.attach(
            to: restoredController,
            for: url
        )

        XCTAssertEqual(restoredCount, installed)

        await restored.shutdown()

        print("PASS: Live filter download")
        print("PASS: Optimized database activation")
        print("PASS: Existing session refresh")
        print("PASS: Conservative network policy retained")
        print("PASS: Persistent database restoration")
        print("PASS: Native protection after restart")
    }
}
