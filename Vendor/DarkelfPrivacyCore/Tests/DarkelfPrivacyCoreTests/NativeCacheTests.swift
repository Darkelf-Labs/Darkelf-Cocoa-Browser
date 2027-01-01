import Foundation
import XCTest
import WebKit
@testable import DarkelfPrivacyCore

final class NativeCacheTests: XCTestCase {

    @MainActor
    func testRepeatedNavigationCache() async throws {

        let database = try ProtectedDatabase.prepare("""
        ##.advertisement
        example.com##.banner
        """)

        let controller = WKUserContentController()
        let shield = PrivacyShield()

        defer { shield.disable() }

        let initialStart = Date()

        _ = try await shield.installPartitions(
            database.database.partitions,
            on: controller,
            identity: database.identity
        )

        let initialTime = Date().timeIntervalSince(initialStart)

        XCTAssertEqual(shield.nativeInstallations, 1)

        let cachedStart = Date()

        for _ in 0..<100 {

            _ = try await shield.installPartitions(
                database.database.partitions,
                on: controller,
                identity: database.identity
            )
        }

        let cachedTime = Date().timeIntervalSince(cachedStart)

        XCTAssertEqual(shield.cacheHits, 100)
        XCTAssertEqual(shield.nativeInstallations, 1)

        print("\n===== NATIVE CACHE BENCHMARK =====")
        print("Initial installation seconds:", initialTime)
        print("100 cached activations seconds:", cachedTime)
        print("Average cached activation ms:", cachedTime * 10)
        print("Cache hits:", shield.cacheHits)
        print("Native installations:", shield.nativeInstallations)
        print("PASS: Redundant native installations eliminated")
    }

    @MainActor
    func testCacheInvalidation() async throws {

        let first = try ProtectedDatabase.prepare("##.ad-one")
        let second = try ProtectedDatabase.prepare("##.ad-two")

        let controller = WKUserContentController()
        let shield = PrivacyShield()

        defer { shield.disable() }

        _ = try await shield.installPartitions(
            first.database.partitions,
            on: controller,
            identity: first.identity
        )

        _ = try await shield.installPartitions(
            second.database.partitions,
            on: controller,
            identity: second.identity
        )

        XCTAssertEqual(shield.nativeInstallations, 2)
        XCTAssertEqual(shield.cacheHits, 0)

        shield.disable()

        _ = try await shield.installPartitions(
            second.database.partitions,
            on: controller,
            identity: second.identity
        )

        XCTAssertEqual(shield.nativeInstallations, 3)

        print("PASS: Updated database invalidates cache")
        print("PASS: Disabling protection invalidates cache")
    }

    @MainActor
    func testControllerIsolation() async throws {

        let database = try ProtectedDatabase.prepare("##.ad")

        let first = WKUserContentController()
        let second = WKUserContentController()

        let shield = PrivacyShield()

        defer { shield.disable() }

        _ = try await shield.installPartitions(
            database.database.partitions,
            on: first,
            identity: database.identity
        )

        _ = try await shield.installPartitions(
            database.database.partitions,
            on: second,
            identity: database.identity
        )

        XCTAssertEqual(shield.nativeInstallations, 2)
        XCTAssertEqual(shield.cacheHits, 0)

        print("PASS: Cache respects controller ownership")
    }
}
