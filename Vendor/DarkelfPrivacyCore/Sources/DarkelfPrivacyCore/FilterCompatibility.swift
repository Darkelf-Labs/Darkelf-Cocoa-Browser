import Foundation

public struct FilterCompatibilityReport: Sendable {
    public let supportedBlocks: Int
    public let supportedExceptions: Int
    public let unsupportedBlocks: Int
    public let unsupportedExceptions: Int
    public let unsupportedModifiers: [String: Int]

    public var requiresReview: Bool {
        unsupportedExceptions > 0
    }
}

public enum FilterCompatibility {

    public static func audit(
        _ input: String
    ) -> FilterCompatibilityReport {

        var supportedBlocks = 0
        var supportedExceptions = 0
        var unsupportedBlocks = 0
        var unsupportedExceptions = 0
        var modifiers: [String: Int] = [:]

        for raw in input.components(separatedBy: .newlines) {

            let line = raw.trimmingCharacters(in: .whitespaces)

            guard !line.isEmpty,
                  !line.hasPrefix("!"),
                  !line.hasPrefix("[")
            else { continue }

            if ["##", "#@#", "#?#", "#$#", "#%#"]
                .contains(where: { line.contains($0) }) {
                continue
            }

            let exception = line.hasPrefix("@@")
            let result = Compiler.compile(line)
            let supported = !result.rules.isEmpty

            switch (exception, supported) {
            case (false, true):
                supportedBlocks += 1
            case (true, true):
                supportedExceptions += 1
            case (false, false):
                unsupportedBlocks += 1
            case (true, false):
                unsupportedExceptions += 1
            }

            if !supported,
               let index = line.firstIndex(of: "$") {

                let options = line[line.index(after: index)...]

                for option in options.split(separator: ",") {
                    let name = option.split(
                        separator: "=",
                        maxSplits: 1
                    ).first.map(String.init) ?? String(option)

                    modifiers[name, default: 0] += 1
                }
            }
        }

        return FilterCompatibilityReport(
            supportedBlocks: supportedBlocks,
            supportedExceptions: supportedExceptions,
            unsupportedBlocks: unsupportedBlocks,
            unsupportedExceptions: unsupportedExceptions,
            unsupportedModifiers: modifiers
        )
    }
}
