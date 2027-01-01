import Foundation

public struct OptimizedDatabase {

    public let network: [Compilation]
    public let cosmetic: [Compilation]

    public var partitions: [Compilation] {
        network + cosmetic
    }

    public var installedRuleCount: Int {
        partitions.reduce(0) {
            $0 + $1.rules.count
        }
    }

    public var partitionCount: Int {
        partitions.count
    }

    public static func compile(
        _ input: String,
        includeNetwork: Bool = false
    ) throws -> OptimizedDatabase {

        let network: [Compilation]

        if includeNetwork {
            network = try PartitionManager.partition(
                Compiler.compile(input)
            )
        } else {
            network = []
        }

        let cosmetic = try CosmeticPartitionManager.partition(
            CosmeticCompiler.compile(input),
            exceptions: CosmeticExceptionEngine.compile(input)
        )

        return OptimizedDatabase(
            network: network,
            cosmetic: cosmetic
        )
    }
}
