import Foundation

public enum PartitionManager {

    public enum Failure: Error {
        case invalidLimit
        case tooManyExceptions
        case unsupportedAction
    }

    public static func partition(
        _ compilation: Compilation,
        limit: Int = 40_000
    ) throws -> [Compilation] {

        guard limit > 0, limit <= 50_000 else {
            throw Failure.invalidLimit
        }

        guard compilation.rules.allSatisfy({
            $0.action.type == "block" ||
            $0.action.type == "ignore-previous-rules" ||
            $0.action.type == "css-display-none"
        }) else {
            throw Failure.unsupportedAction
        }


        let cosmetics = compilation.rules.filter {
            $0.action.type == "css-display-none"
        }

        var cosmeticPartitions: [Compilation] = []

        for start in stride(
            from: 0,
            to: cosmetics.count,
            by: limit
        ) {
            let end = min(start + limit, cosmetics.count)

            cosmeticPartitions.append(
                Compilation(
                    rules: Array(cosmetics[start..<end]),
                    skipped: 0
                )
            )
        }

        let blocks = compilation.rules.filter {
            $0.action.type == "block"
        }

        let exceptions = compilation.rules.filter {
            $0.action.type == "ignore-previous-rules"
        }

        guard exceptions.count < limit else {
            throw Failure.tooManyExceptions
        }

        guard !blocks.isEmpty else {
            return cosmeticPartitions
        }

        let capacity = limit - exceptions.count
        var partitions: [Compilation] = []

        for start in stride(
            from: 0,
            to: blocks.count,
            by: capacity
        ) {
            let end = min(start + capacity, blocks.count)

            let rules =
                Array(blocks[start..<end]) + exceptions

            partitions.append(
                Compilation(rules: rules, skipped: 0)
            )
        }

        return partitions + cosmeticPartitions
    }
}
