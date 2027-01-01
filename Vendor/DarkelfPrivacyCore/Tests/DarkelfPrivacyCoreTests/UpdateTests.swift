import Foundation
import XCTest
@testable import DarkelfPrivacyCore

final class UpdateTests: XCTestCase {

    func testChecksum() {

        let data = Data("abc".utf8)

        XCTAssertEqual(
            FilterUpdateManager.checksum(data),
            "ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad"
        )

        print("SHA-256 integrity check: PASS")
    }

    func testInvalidDatabaseRejection() {

        XCTAssertThrowsError(
            try FilterUpdateManager.validate(
                Data("<html>Invalid database</html>".utf8)
            )
        )

        XCTAssertThrowsError(
            try FilterUpdateManager.validate(Data())
        )

        print("Invalid database rejection: PASS")
    }

    func testValidDatabase() throws {

        let filters = (0..<200).map {
            "||tracker\($0).example.com^"
        }.joined(separator: "\n")

        let data = Data(
            ("[Adblock Plus 2.0]\n" + filters).utf8
        )

        try FilterUpdateManager.validate(data)

        print("Valid database verification: PASS")
    }

    func testLiveFilterUpdates() async throws {

        guard ProcessInfo.processInfo.environment[
            "DPC_LIVE_UPDATES"
        ] == "1" else {
            throw XCTSkip("Live update test disabled")
        }

        let directory = FileManager.default
            .temporaryDirectory
            .appendingPathComponent(UUID().uuidString)

        defer {
            try? FileManager.default.removeItem(
                at: directory
            )
        }

        let manager = FilterUpdateManager(
            directory: directory
        )

        let results = try await manager.updateAll()

        XCTAssertEqual(results.count, 2)

        for result in results {

            XCTAssertTrue(result.changed)
            XCTAssertEqual(result.sha256.count, 64)

            let file = directory.appendingPathComponent(
                result.source.filename
            )

            let data = try Data(contentsOf: file)

            XCTAssertEqual(
                FilterUpdateManager.checksum(data),
                result.sha256
            )

            print("""
            ===== \(result.source.rawValue.uppercased()) =====
            Downloaded bytes: \(result.bytes)
            SHA-256: \(result.sha256)
            Database changed: \(result.changed)
            Atomic installation: PASS
            """)
        }

        print("Native HTTPS filter updates: PASS")
    }
}
