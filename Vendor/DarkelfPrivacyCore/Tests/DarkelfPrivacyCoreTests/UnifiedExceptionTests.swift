import Foundation
import XCTest
import WebKit
@testable import DarkelfPrivacyCore

final class UnifiedExceptionTests: XCTestCase {

    func testUnifiedExceptionIntegration() throws {

        let input = """
        ||tracker.example^
        ##.generic-ad
        example.com##.specific-ad
        @@||example.com^$generichide
        """

        let result = UnifiedCompiler.compile(input)

        XCTAssertEqual(result.network.rules.count, 1)
        XCTAssertEqual(result.cosmetic.rules.count, 2)
        XCTAssertEqual(result.totalRules, 3)

        let generic = try XCTUnwrap(
            result.cosmetic.rules.first {
                $0.action.selector == ".generic-ad"
            }
        )

        let specific = try XCTUnwrap(
            result.cosmetic.rules.first {
                $0.action.selector == ".specific-ad"
            }
        )

        XCTAssertEqual(
            Set(generic.trigger.unlessDomain ?? []),
            Set(["example.com", "*.example.com"])
        )

        XCTAssertNil(specific.trigger.unlessDomain)

        print("PASS: Network protection preserved")
        print("PASS: Generic cosmetic exceptions applied")
        print("PASS: Specific cosmetic protection preserved")
    }

    @MainActor
    func testFullUnifiedDatabase() async throws {

        let root = URL(
            fileURLWithPath: FileManager.default.currentDirectoryPath
        )

        var inputs: [String] = []

        for name in ["easylist.txt", "easyprivacy.txt"] {

            let input = try String(
                contentsOf: root
                    .appendingPathComponent("Filters")
                    .appendingPathComponent(name),
                encoding: .utf8
            )

            inputs.append(input)
        }

        let input = inputs.joined(separator: "\n")

        let original = CosmeticCompiler.compile(input)
        let exceptions = CosmeticExceptionEngine.compile(input)

        let start = Date()
        let result = UnifiedCompiler.compile(input)

        let compilationTime = Date().timeIntervalSince(start)

        let originalBytes = try original.json().utf8.count
        let updatedBytes = try result.cosmetic.json().utf8.count

        print("\n===== UNIFIED DATABASE =====")
        print("Network rules:", result.network.rules.count)
        print("Cosmetic rules:", result.cosmetic.rules.count)
        print("Total rules:", result.totalRules)
        print("Supported cosmetic exceptions:", exceptions.supported)
        print("Unsupported cosmetic exceptions:", exceptions.unsupported)
        print("Exception domains:", exceptions.domains.count)
        print("Compilation seconds:", compilationTime)

        print("\n===== DATABASE SIZE =====")
        print("Original cosmetic bytes:", originalBytes)
        print("Updated cosmetic bytes:", updatedBytes)

        if originalBytes > 0 {
            print(
                "Size multiplier:",
                Double(updatedBytes) / Double(originalBytes)
            )
        }

        let controller = WKUserContentController()
        let shield = PrivacyShield()

        defer { shield.disable() }

        let installationStart = Date()

        let installed = try await shield.install(
            result.combined,
            on: controller
        )

        XCTAssertEqual(installed, result.totalRules)

        print("\n===== NATIVE WEBKIT =====")
        print("Installed rules:", installed)
        print("Installed partitions:", shield.installedListCount)
        print(
            "Installation seconds:",
            Date().timeIntervalSince(installationStart)
        )

        shield.disable()

        XCTAssertFalse(shield.isEnabled)

        print("PASS: Unified native installation")
        print("PASS: Unified native removal")
    }
}
