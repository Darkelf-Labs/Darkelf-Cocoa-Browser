import Foundation
import XCTest
@testable import DarkelfPrivacyCore

final class ExceptionAuditTests: XCTestCase {

    func testUnsupportedExceptions() throws {

        let root = URL(
            fileURLWithPath: FileManager.default.currentDirectoryPath
        )

        var rejected: [String] = []
        var categories: [String: Int] = [:]

        for name in ["easylist.txt", "easyprivacy.txt"] {

            let input = try String(
                contentsOf: root
                    .appendingPathComponent("Filters")
                    .appendingPathComponent(name),
                encoding: .utf8
            )

            var supported = 0
            var unsupported = 0

            for raw in input.components(separatedBy: .newlines) {

                let line = raw.trimmingCharacters(in: .whitespaces)

                guard line.hasPrefix("@@") else { continue }

                let result = Compiler.compile(line)

                if !result.rules.isEmpty {
                    supported += 1
                    continue
                }

                unsupported += 1
                rejected.append("[\(name)] \(line)")

                let body = String(line.dropFirst(2))
                let parts = body.components(separatedBy: "$")

                if !body.hasPrefix("||") {
                    categories["Non-domain-anchored pattern",
                               default: 0] += 1
                }

                if parts.count > 1 {
                    for modifier in parts[1].split(separator: ",") {

                        let key = modifier.split(
                            separator: "=",
                            maxSplits: 1
                        ).first.map(String.init) ?? String(modifier)

                        categories[key, default: 0] += 1
                    }
                } else {
                    categories["No modifiers",
                               default: 0] += 1
                }
            }

            print("\n===== \(name) =====")
            print("Supported exceptions:", supported)
            print("Unsupported exceptions:", unsupported)
        }

        print("\n===== REJECTED RULE CHARACTERISTICS =====")

        for (name, count) in categories.sorted(
            by: { $0.value > $1.value }
        ) {
            print("\(name): \(count)")
        }

        let reports = root.appendingPathComponent("Reports")

        try FileManager.default.createDirectory(
            at: reports,
            withIntermediateDirectories: true
        )

        let report = reports.appendingPathComponent(
            "UnsupportedExceptions.txt"
        )

        try rejected.joined(separator: "\n").write(
            to: report,
            atomically: true,
            encoding: .utf8
        )

        print("\nTotal unsupported exceptions:", rejected.count)
        print("Report:", report.path)
    }
}
