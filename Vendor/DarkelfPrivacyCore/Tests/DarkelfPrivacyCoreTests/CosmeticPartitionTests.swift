import Foundation
import XCTest
@testable import DarkelfPrivacyCore

final class CosmeticPartitionTests: XCTestCase {

    func testPartitionIsolation() throws {

        let input = """
        ##.generic-ad
        ##.generic-banner
        example.com##.specific-ad
        @@||example.com^$generichide
        """

        let cosmetic = CosmeticCompiler.compile(input)
        let exceptions = CosmeticExceptionEngine.compile(input)

        let partitions = try CosmeticPartitionManager.partition(
            cosmetic,
            exceptions: exceptions
        )

        XCTAssertEqual(partitions.count, 2)

        XCTAssertEqual(partitions[0].rules.count, 3)
        XCTAssertEqual(partitions[1].rules.count, 1)

        XCTAssertEqual(
            partitions[0].rules.last?.action.type,
            "ignore-previous-rules"
        )

        XCTAssertTrue(partitions[1].rules.allSatisfy {
            $0.action.type == "css-display-none"
        })

        print("PASS: Generic and specific partition isolation")
    }

    func testExceptionReplication() throws {

        let input = """
        ##.ad-one
        ##.ad-two
        ##.ad-three
        ##.ad-four
        @@||example.com^$generichide
        """

        let partitions = try CosmeticPartitionManager.partition(
            CosmeticCompiler.compile(input),
            exceptions: CosmeticExceptionEngine.compile(input),
            limit: 3
        )

        XCTAssertEqual(partitions.count, 2)

        for partition in partitions {

            XCTAssertEqual(partition.rules.count, 3)

            XCTAssertEqual(
                partition.rules.last?.action.type,
                "ignore-previous-rules"
            )
        }

        print("PASS: Shared exceptions replicated correctly")
    }

    func testFullDatabaseOptimization() throws {

        let root = URL(
            fileURLWithPath: FileManager.default.currentDirectoryPath
        )

        var inputs: [String] = []

        for name in ["easylist.txt", "easyprivacy.txt"] {

            inputs.append(
                try String(
                    contentsOf: root
                        .appendingPathComponent("Filters")
                        .appendingPathComponent(name),
                    encoding: .utf8
                )
            )
        }

        let input = inputs.joined(separator: "\n")

        let original = CosmeticCompiler.compile(input)
        let exceptions = CosmeticExceptionEngine.compile(input)

        let previous = CosmeticExceptionEngine.apply(
            exceptions,
            to: original
        )

        let optimized = try CosmeticPartitionManager.partition(
            original,
            exceptions: exceptions
        )

        let originalBytes = try original.json().utf8.count
        let previousBytes = try previous.json().utf8.count

        let optimizedBytes = try optimized.reduce(0) {
            $0 + (try $1.json().utf8.count)
        }

        let reduction = 100.0 * (
            1.0 - Double(optimizedBytes)
                / Double(previousBytes)
        )

        print("\n===== COSMETIC OPTIMIZATION =====")
        print("Original bytes:", originalBytes)
        print("Previous bytes:", previousBytes)
        print("Optimized bytes:", optimizedBytes)
        print("Reduction percentage:", reduction)
        print("Optimized partitions:", optimized.count)

        for (index, partition) in optimized.enumerated() {

            print("Partition \(index + 1):")
            print("  Rules:", partition.rules.count)
            print("  Exceptions:", partition.rules.filter {
                $0.action.type == "ignore-previous-rules"
            }.count)
        }

        XCTAssertLessThan(optimizedBytes, previousBytes)

        XCTAssertEqual(
            optimized.flatMap { $0.rules }.filter {
                $0.action.type == "css-display-none"
            }.count,
            original.rules.count
        )

        print("PASS: Database size reduction")
        print("PASS: All original cosmetic rules preserved")
    }
}
