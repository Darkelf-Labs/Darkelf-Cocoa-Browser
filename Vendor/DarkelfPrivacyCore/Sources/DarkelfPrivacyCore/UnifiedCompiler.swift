import Foundation

public struct UnifiedCompilation {

    public let network: Compilation
    public let cosmetic: Compilation

    public var totalRules: Int {
        network.rules.count + cosmetic.rules.count
    }

    public var combined: Compilation {
        Compilation(
            rules: network.rules + cosmetic.rules,
            skipped: network.skipped
        )
    }
}

public enum UnifiedCompiler {

    public static func compile(
        _ input: String
    ) -> UnifiedCompilation {

        let network = Compiler.compile(input)

        let rawCosmetic = CosmeticCompiler.compile(input)

        let exceptions = CosmeticExceptionEngine.compile(input)

        let cosmetic = CosmeticExceptionEngine.apply(
            exceptions,
            to: rawCosmetic
        )

        return UnifiedCompilation(
            network: network,
            cosmetic: cosmetic
        )
    }
}
