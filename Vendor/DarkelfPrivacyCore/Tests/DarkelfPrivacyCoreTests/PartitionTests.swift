import Foundation
import XCTest
@testable import DarkelfPrivacyCore

final class PartitionTests: XCTestCase {

    func testExceptionPreservation() throws {

        let source = """
        ||one.example.com^
        ||two.example.com^
        ||three.example.com^
        @@||allowed.example.com^
        """

        let compilation = Compiler.compile(source)

        let partitions = try PartitionManager.partition(
            compilation,
            limit: 3
        )

        XCTAssertEqual(partitions.count, 2)

        for partition in partitions {
            XCTAssertLessThanOrEqual(
                partition.rules.count, 3
            )

            XCTAssertEqual(
                partition.rules.last?.action.type,
                "ignore-previous-rules"
            )
        }

        print("Exception preservation: PASS")
    }

    func testFullDatabasePartitioning() throws {

        let root = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .deletingLastPathComponent()

        let filters = root.appendingPathComponent("Filters")

        var source = ""

        for name in ["easylist.txt", "easyprivacy.txt"] {
            let file = filters.appendingPathComponent(name)

            guard FileManager.default.fileExists(
                atPath: file.path
            ) else {
                throw XCTSkip("Missing \(name)")
            }

            source += try String(
                contentsOf: file,
                encoding: .utf8
            ) + "\n"
        }

        let compilation = Compiler.compile(source)

        let partitions = try PartitionManager.partition(
            compilation
        )

        print("\n===== DARKELF PARTITION AUDIT =====")
        print("Original rules: \(compilation.rules.count)")
        print("Partitions: \(partitions.count)")

        var totalBlocks = 0

        for (index, partition) in partitions.enumerated() {

            let blocks = partition.rules.filter {
                $0.action.type == "block"
            }.count

            let exceptions = partition.rules.filter {
                $0.action.type == "ignore-previous-rules"
            }.count

            totalBlocks += blocks

            XCTAssertLessThanOrEqual(
                partition.rules.count, 40_000
            )

            print("""
            Partition \(index + 1):
              Total: \(partition.rules.count)
              Blocks: \(blocks)
              Exceptions: \(exceptions)
            """)
        }

        XCTAssertEqual(
            totalBlocks,
            compilation.rules.filter {
                $0.action.type == "block"
            }.count
        )

        print("Partition integrity: PASS")
    }
}
