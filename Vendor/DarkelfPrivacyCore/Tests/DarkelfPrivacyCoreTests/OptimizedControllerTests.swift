import Foundation
import XCTest
import WebKit
@testable import DarkelfPrivacyCore

final class OptimizedControllerTests: XCTestCase {

    @MainActor
    func testDefaultAndFallback() async throws {

        for requestNetwork in [false, true] {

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
                bundledFilters: """
                ||tracker.example^
                @@||tracker.example^$unsupported
                ##.generic-ad
                example.com##.specific-ad
                @@||example.com^$generichide
                """,
                enableNetwork: requestNetwork
            )

            XCTAssertTrue(privacy.status().ready)
            XCTAssertEqual(privacy.status().networkRules, 0)
            XCTAssertEqual(privacy.status().cosmeticRules, 2)
            XCTAssertEqual(privacy.status().totalRules, 3)

            let controller = WKUserContentController()
            let url = URL(string: "https://example.com/")!

            let installed = try await privacy.attach(
                to: controller,
                for: url
            )

            XCTAssertEqual(installed, 3)

            try await privacy.setGlobalProtection(false)

            let disabled = try await privacy.attach(
                to: controller,
                for: url
            )

            XCTAssertEqual(disabled, 0)

            try await privacy.setGlobalProtection(true)

            let restored = try await privacy.attach(
                to: controller,
                for: url
            )

            XCTAssertEqual(restored, 3)

            privacy.detach(from: controller)

            XCTAssertEqual(
                privacy.status().attachedControllers,
                0
            )

            await privacy.shutdown()

            print("PASS: Network requested:", requestNetwork)
            print("PASS: Optimized cosmetic activation")
            print("PASS: Global protection controls")
            print("PASS: Controller detachment")
        }
    }
}
