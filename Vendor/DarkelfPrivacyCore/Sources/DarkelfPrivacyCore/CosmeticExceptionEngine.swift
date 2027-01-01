import Foundation

public enum CosmeticExceptionEngine {

    public struct Result {
        public let domains: [String]
        public let supported: Int
        public let unsupported: Int
    }

    public static func compile(_ input: String) -> Result {

        var domains = Set<String>()
        var supported = 0
        var unsupported = 0

        let pattern =
            #"^@@\|\|([a-zA-Z0-9-]+(?:\.[a-zA-Z0-9-]+)+)\^\$generichide$"#

        let regex = try! NSRegularExpression(pattern: pattern)

        for raw in input.components(separatedBy: .newlines) {

            let line = raw.trimmingCharacters(in: .whitespaces)

            guard line.hasPrefix("@@"),
                  line.contains("$generichide")
                    || line.contains(",generichide")
            else { continue }

            guard let match = regex.firstMatch(
                in: line,
                range: NSRange(line.startIndex..., in: line)
            ),
            let range = Range(match.range(at: 1), in: line)
            else {
                unsupported += 1
                continue
            }

            let domain = String(line[range]).lowercased()

            domains.insert(domain)
            supported += 1
        }

        return Result(
            domains: domains.sorted(),
            supported: supported,
            unsupported: unsupported
        )
    }

    public static func apply(
        _ exceptions: Result,
        to compilation: Compilation
    ) -> Compilation {

        let exclusions = exceptions.domains.flatMap {
            [$0, "*." + $0]
        }

        let rules = compilation.rules.map { original -> Rule in

            var rule = original

            guard rule.action.type == "css-display-none",
                  rule.trigger.ifDomain?.isEmpty ?? true
            else {
                return rule
            }

            let existing = rule.trigger.unlessDomain ?? []

            let merged = Set(existing + exclusions).sorted()

            rule.trigger.unlessDomain =
                merged.isEmpty ? nil : merged

            return rule
        }

        return Compilation(
            rules: rules,
            skipped: compilation.skipped
        )
    }
}
