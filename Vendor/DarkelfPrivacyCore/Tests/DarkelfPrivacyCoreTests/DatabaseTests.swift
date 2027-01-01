import Foundation
import XCTest
import WebKit
@testable import DarkelfPrivacyCore

final class DatabaseTests: XCTestCase {

    @MainActor
    func testMissingDatabase() throws {

        let manager = DatabaseManager(
            directory: FileManager.default
                .temporaryDirectory
                .appendingPathComponent(UUID().uuidString)
        )

        XCTAssertThrowsError(
            try manager.loadActive()
        )

        print("Missing database handling: PASS")
    }

    @MainActor
    func testTransactionalDatabase() async throws {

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

        let manager = DatabaseManager(
            directory: directory
        )

        let first = try await manager.update()

        let compilation = try manager.loadActive()

        XCTAssertEqual(
            compilation.network.rules.count,
            first.networkRules
        )

        XCTAssertEqual(
            compilation.cosmetic.rules.count,
            first.cosmeticRules
        )

        print("Transactional installation: PASS")
        print("Network rules: \(first.networkRules)")
        print("Cosmetic rules: \(first.cosmeticRules)")
        print("Total rules: \(compilation.totalRules)")

        let second = try await manager.update()

        XCTAssertNotEqual(first.version, second.version)

        let previousDirectory = directory
            .appendingPathComponent("versions")
            .appendingPathComponent(first.version)

        XCTAssertTrue(
            FileManager.default.fileExists(
                atPath: previousDirectory.path
            )
        )

        print("Previous database preservation: PASS")

        let active = try manager.activeSnapshot()

        XCTAssertEqual(active.version, second.version)

        print("Atomic database activation: PASS")

        let activeFilter = directory
            .appendingPathComponent("versions")
            .appendingPathComponent(second.version)
            .appendingPathComponent("easylist.txt")

        let original = try Data(contentsOf: activeFilter)

        var modified = original

        modified.append(
            Data("\n! Integrity test\n".utf8)
        )

        try modified.write(
            to: activeFilter,
            options: .atomic
        )

        XCTAssertThrowsError(
            try manager.loadActive()
        )

        print("Database tampering detection: PASS")

        try original.write(
            to: activeFilter,
            options: .atomic
        )

        let restored = try manager.loadActive()

        XCTAssertEqual(
            restored.totalRules,
            second.networkRules + second.cosmeticRules
        )

        print("Database integrity restoration: PASS")
    }
}
