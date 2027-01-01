import Foundation
import XCTest
import WebKit
@testable import DarkelfPrivacyCore

final class ControllerLifecycleTests: XCTestCase {

    @MainActor
    func testDetachedSession() async throws {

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

        _ = try await privacy.attach(
            to: controller,
            for: url
        )

        XCTAssertEqual(
            privacy.status().attachedControllers,
            1
        )

        privacy.detach(from: controller)

        XCTAssertEqual(
            privacy.status().attachedControllers,
            0
        )

        await privacy.shutdown()

        print("PASS: Detached session removed")
    }

    @MainActor
    func testShutdownPreventsReattachment() async throws {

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

        _ = try await privacy.attach(
            to: controller,
            for: url
        )

        await privacy.shutdown()

        do {

            _ = try await privacy.attach(
                to: controller,
                for: url
            )

            XCTFail("Shutdown controller accepted attachment")

        } catch DarkelfPrivacyController.Failure.shuttingDown {

            print("PASS: Post-shutdown attachment rejected")
        }

        XCTAssertEqual(
            privacy.status().attachedControllers,
            0
        )
    }

    @MainActor
    func testMultipleIndependentSessions() async throws {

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

        let controllers = (0..<10).map { _ in
            WKUserContentController()
        }

        for (index, controller) in controllers.enumerated() {

            let url = URL(
                string: "https://site\(index).example.com/"
            )!

            let installed = try await privacy.attach(
                to: controller,
                for: url
            )

            XCTAssertEqual(installed, 1)
        }

        XCTAssertEqual(
            privacy.status().attachedControllers,
            10
        )

        for controller in controllers.prefix(5) {
            privacy.detach(from: controller)
        }

        XCTAssertEqual(
            privacy.status().attachedControllers,
            5
        )

        await privacy.shutdown()

        XCTAssertEqual(
            privacy.status().attachedControllers,
            0
        )

        print("PASS: Ten independent controller sessions")
        print("PASS: Selective session removal")
        print("PASS: Complete shutdown cleanup")
    }
}
