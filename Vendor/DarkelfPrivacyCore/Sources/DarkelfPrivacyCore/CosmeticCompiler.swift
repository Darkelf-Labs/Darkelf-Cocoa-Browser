import Foundation

public enum CosmeticCompiler {

    public static func compile(
        _ input: String
    ) -> Compilation {

        var rules: [Rule] = []
        var skipped = 0
        var seen = Set<String>()
        var exceptions = Set<String>()

        let lines = input.components(separatedBy: .newlines)

        // Conservatively suppress selectors with exceptions.
        for raw in lines {

            let line = raw.trimmingCharacters(in: .whitespaces)

            if let range = line.range(of: "#@#") {

                let selector = String(line[range.upperBound...])
                    .trimmingCharacters(in: .whitespaces)

                exceptions.insert(selector)
            }
        }

        for raw in lines {

            let line = raw.trimmingCharacters(in: .whitespaces)

            guard !line.hasPrefix("!"),
                  let range = line.range(of: "##") else {
                continue
            }

            let scope = String(line[..<range.lowerBound])

            let selector = String(line[range.upperBound...])
                .trimmingCharacters(in: .whitespaces)

            guard !selector.isEmpty,
                  !exceptions.contains(selector),
                  !selector.contains(":has("),
                  !selector.contains(":has-text("),
                  !selector.contains(":contains("),
                  !selector.contains(":matches-"),
                  !selector.contains(":xpath("),
                  !selector.contains(":upward("),
                  !selector.contains(":style("),
                  !selector.contains("+js("),
                  !selector.contains("{"),
                  !selector.contains("}"),
                  !selector.contains(";"),
                  selector.utf8.count <= 1024 else {

                skipped += 1
                continue
            }

            var domains: [String] = []

            if !scope.isEmpty {

                let entries = scope.components(separatedBy: ",")

                guard entries.allSatisfy({
                    $0.range(
                        of: #"^[a-zA-Z0-9-]+(\.[a-zA-Z0-9-]+)+$"#,
                        options: .regularExpression
                    ) != nil
                }) else {
                    skipped += 1
                    continue
                }

                domains = entries.map {
                    "*" + $0.lowercased()
                }.sorted()
            }

            let key = domains.joined(separator: ",")
                + "##" + selector

            guard seen.insert(key).inserted else {
                continue
            }

            let rule = Rule(
                trigger: .init(
                    urlFilter: ".*",
                    ifDomain: domains.isEmpty ? nil : domains
                ),
                action: .init(
                    type: "css-display-none",
                    selector: selector
                )
            )

            rules.append(rule)
        }

        return Compilation(
            rules: rules,
            skipped: skipped
        )
    }
}
