import Foundation
import XCTest
@testable import DarkelfPrivacyCore

final class SitePolicyTests: XCTestCase {

    func testSitePolicies() async throws {

        let directory = FileManager.default
            .temporaryDirectory
            .appendingPathComponent(UUID().uuidString)

        defer {
            try? FileManager.default.removeItem(at: directory)
        }

        let storage = directory.appendingPathComponent(
            "site-policies.json"
        )

        let manager = try SitePolicyManager(storage: storage)

        let example = URL(string: "https://example.com/")!
        let other = URL(string: "https://other.com/")!
        let subdomain = URL(string: "https://sub.example.com/")!

        let initial = try await manager.protection(for: example)
        XCTAssertEqual(initial, .enabled)

        try await manager.setProtection(
            .disabled,
            for: "EXAMPLE.COM"
        )

        let disabled = try await manager.protection(for: example)
        let unaffected = try await manager.protection(for: other)
        let sub = try await manager.protection(for: subdomain)

        XCTAssertEqual(disabled, .disabled)
        XCTAssertEqual(unaffected, .enabled)
        XCTAssertEqual(sub, .enabled)

        print("Per-site protection: PASS")
        print("Host normalization: PASS")
        print("Exact-host isolation: PASS")

        let restored = try SitePolicyManager(storage: storage)

        let persisted = try await restored.protection(for: example)
        XCTAssertEqual(persisted, .disabled)

        print("Persistent site preferences: PASS")

        try await restored.setGlobalProtection(false)

        let globalOff = try await restored.protection(for: other)
        XCTAssertEqual(globalOff, .disabled)

        try await restored.setGlobalProtection(true)

        let globalOn = try await restored.protection(for: other)
        XCTAssertEqual(globalOn, .enabled)

        print("Global protection controls: PASS")

        try await restored.resetProtection(for: "example.com")

        let reset = try await restored.protection(for: example)
        XCTAssertEqual(reset, .enabled)

        try await restored.resetAll()

        let policies = await restored.allPolicies()
        XCTAssertTrue(policies.isEmpty)

        print("Site preference reset: PASS")
    }

    func testInvalidHosts() {

        XCTAssertThrowsError(
            try SitePolicyManager.normalizeHost(
                "https://example.com/path"
            )
        )

        XCTAssertThrowsError(
            try SitePolicyManager.normalizeHost(
                "example.com@other.com"
            )
        )

        XCTAssertThrowsError(
            try SitePolicyManager.normalizeHost("")
        )

        print("Invalid host rejection: PASS")
    }
}
