import Foundation

public enum CosmeticPartitionManager {

    public enum Failure: Error {
        case invalidLimit
        case tooManyExceptions
        case invalidAction
    }

    public static func partition(
        _ compilation: Compilation,
        exceptions: CosmeticExceptionEngine.Result,
        limit: Int = 40_000
    ) throws -> [Compilation] {

        guard limit > 0, limit <= 50_000 else {
            throw Failure.invalidLimit
        }

        guard compilation.rules.allSatisfy({
            $0.action.type == "css-display-none"
        }) else {
            throw Failure.invalidAction
        }

        let generic = compilation.rules.filter {
            $0.trigger.ifDomain?.isEmpty ?? true
        }

        let specific = compilation.rules.filter {
            !($0.trigger.ifDomain?.isEmpty ?? true)
        }

        let exceptionRules: [Rule] = exceptions.domains.map {
            domain in

            Rule(
                trigger: .init(
                    urlFilter: ".*",
                    ifDomain: [domain, "*" + domain]
                ),
                action: .init(
                    type: "ignore-previous-rules"
                )
            )
        }

        guard exceptionRules.count < limit else {
            throw Failure.tooManyExceptions
        }

        var partitions: [Compilation] = []

        let genericCapacity = limit - exceptionRules.count

        for start in stride(
            from: 0,
            to: generic.count,
            by: genericCapacity
        ) {

            let end = min(
                start + genericCapacity,
                generic.count
            )

            let rules = Array(generic[start..<end])
                + exceptionRules

            partitions.append(
                Compilation(rules: rules, skipped: 0)
            )
        }

        for start in stride(
            from: 0,
            to: specific.count,
            by: limit
        ) {

            let end = min(start + limit, specific.count)

            partitions.append(
                Compilation(
                    rules: Array(specific[start..<end]),
                    skipped: 0
                )
            )
        }

        return partitions
    }
}
