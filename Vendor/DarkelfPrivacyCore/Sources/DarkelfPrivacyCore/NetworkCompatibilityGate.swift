import Foundation

public enum NetworkCompatibilityGate {

    public struct Result {
        public let compilation: Compilation
        public let report: FilterCompatibilityReport
        public let approved: Bool
        public let reason: String
    }

    public static func evaluate(
        _ input: String
    ) -> Result {

        let report = FilterCompatibility.audit(input)

        guard report.unsupportedExceptions == 0 else {
            return Result(
                compilation: Compilation(
                    rules: [],
                    skipped: report.unsupportedBlocks
                        + report.unsupportedExceptions
                ),
                report: report,
                approved: false,
                reason: "Unsupported network exceptions require review."
            )
        }

        let compilation = Compiler.compile(input)

        guard !compilation.rules.isEmpty,
              report.supportedBlocks > 0 else {
            return Result(
                compilation: compilation,
                report: report,
                approved: false,
                reason: "No usable network blocking rules."
            )
        }

        return Result(
            compilation: compilation,
            report: report,
            approved: true,
            reason: "Passed parser compatibility gate."
        )
    }
}
