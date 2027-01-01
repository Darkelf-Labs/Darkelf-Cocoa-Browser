import Foundation
import XCTest
@testable import DarkelfPrivacyCore

private actor UpdateCounter {

    private var count = 0

    func increment() {
        count += 1
    }

    func value() -> Int {
        count
    }
}

final class SchedulerTests: XCTestCase {

    func testManualUpdateAndPersistence() async throws {

        let directory = FileManager.default
            .temporaryDirectory
            .appendingPathComponent(UUID().uuidString)

        defer {
            try? FileManager.default.removeItem(at: directory)
        }

        let file = directory.appendingPathComponent(
            "last-update.json"
        )

        let counter = UpdateCounter()

        let scheduler = UpdateScheduler(
            stateFile: file
        ) {
            await counter.increment()
        }

        try await scheduler.updateNow()

        let count = await counter.value()
        let status = await scheduler.status()

        XCTAssertEqual(count, 1)
        XCTAssertNotNil(status.lastSuccess)
        XCTAssertNil(status.lastError)
        XCTAssertFalse(status.updating)

        let restored = UpdateScheduler(
            stateFile: file
        ) {}

        let restoredStatus = await restored.status()

        XCTAssertEqual(
            restoredStatus.lastSuccess,
            status.lastSuccess
        )

        print("Manual updates: PASS")
        print("Persistent update timestamp: PASS")
    }

    func testAutomaticScheduling() async throws {

        let directory = FileManager.default
            .temporaryDirectory
            .appendingPathComponent(UUID().uuidString)

        let counter = UpdateCounter()

        let scheduler = UpdateScheduler(
            stateFile: directory.appendingPathComponent(
                "last-update.json"
            ),
            interval: 1,
            retryInterval: 1
        ) {
            await counter.increment()
        }

        await scheduler.start()

        try await Task.sleep(
            nanoseconds: 2_500_000_000
        )

        await scheduler.stop()

        let count = await counter.value()
        let status = await scheduler.status()

        XCTAssertGreaterThanOrEqual(count, 2)
        XCTAssertFalse(status.running)

        print("Automatic update scheduling: PASS")
        print("Scheduler stop control: PASS")
        print("Completed updates: \(count)")

        try? FileManager.default.removeItem(at: directory)
    }

    func testFailureReporting() async throws {

        let scheduler = UpdateScheduler(
            stateFile: FileManager.default
                .temporaryDirectory
                .appendingPathComponent(UUID().uuidString)
        ) {
            throw NSError(
                domain: "DarkelfUpdateTest",
                code: 1
            )
        }

        do {
            try await scheduler.updateNow()
            XCTFail("Expected update failure")
        } catch {
            let status = await scheduler.status()

            XCTAssertNotNil(status.lastError)
            XCTAssertNil(status.lastSuccess)
            XCTAssertFalse(status.updating)
        }

        print("Update failure reporting: PASS")
    }
}
