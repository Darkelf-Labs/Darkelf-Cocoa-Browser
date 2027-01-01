
import Foundation

public struct Rule: Codable, Equatable {

    public struct Trigger: Codable, Equatable {
        public var urlFilter: String
        public var loadType: [String]? = nil
        public var resourceType: [String]? = nil
        public var ifDomain: [String]? = nil
        public var unlessDomain: [String]? = nil

        enum CodingKeys: String, CodingKey {
            case urlFilter = "url-filter"
            case loadType = "load-type"
            case resourceType = "resource-type"
            case ifDomain = "if-domain"
            case unlessDomain = "unless-domain"
        }
    }

    public struct Action: Codable, Equatable {
        public var type: String
        public var selector: String? = nil
    }

    public var trigger: Trigger
    public var action: Action
}

public struct Compilation {
    public let rules: [Rule]
    public let skipped: Int

    public func json() throws -> String {
        String(
            decoding: try JSONEncoder().encode(rules),
            as: UTF8.self
        )
    }
}

public enum Compiler {

    private static let resourceTypes: [String: String] = [
        "script": "script",
        "image": "image",
        "stylesheet": "style-sheet",
        "media": "media",
        "font": "font",
        "popup": "popup",
        "xmlhttprequest": "raw",
        "subdocument": "document"
    ]

    private static let domainPattern =
        #"^[a-z0-9]([a-z0-9-]*[a-z0-9])?(\.[a-z0-9]([a-z0-9-]*[a-z0-9])?)+$"#

    private static func validDomain(_ domain: String) -> Bool {
        domain.range(
            of: domainPattern,
            options: .regularExpression
        ) != nil
    }


    private static func networkPattern(
        _ anchor: String
    ) -> String? {

        guard anchor.hasPrefix("||") else {
            return nil
        }

        let body = String(anchor.dropFirst(2))

        guard let boundary = body.firstIndex(where: {
            $0 == "/" || $0 == "^"
        }) else {
            return nil
        }

        let domain = String(body[..<boundary]).lowercased()
        var suffix = String(body[boundary...])

        let terminalAnchor = suffix.hasSuffix("|")

        if terminalAnchor {
            suffix.removeLast()
        }

        guard validDomain(domain) else {
            return nil
        }

        let prefix = "^https?://([^/:?#@]+\\.)?"
            + domain.replacingOccurrences(
                of: ".", with: "\\."
            )

        if suffix == "^" {
            return prefix + "[/:?#]"
        }

        guard (suffix.hasPrefix("/") || suffix.hasPrefix("^")),

              !suffix.contains("|"),
              !suffix.contains("\\"),
              !suffix.contains(" "),
              suffix.utf8.allSatisfy({
                  $0 >= 33 && $0 <= 126
              }) else {
            return nil
        }

        var pattern = prefix + "(:[0-9]+)?"

        for character in suffix {

            if character == "^" {
                pattern += "[^a-zA-Z0-9_.%\\-]"
            } else if character == "*" {
                pattern += ".*"
            } else if ".+?()[]{}$".contains(character) {
                pattern += "\\" + String(character)
            } else {
                pattern += String(character)
            }
        }

        if terminalAnchor {
            pattern += "$"
        }

        return pattern
    }

    public static func compile(_ input: String) -> Compilation {

        var blocks: [Rule] = []
        var exceptions: [Rule] = []
        var skipped = 0
        var seen = Set<String>()

        for raw in input.components(separatedBy: .newlines) {

            let line = raw.trimmingCharacters(in: .whitespaces)

            if line.isEmpty ||
                line.hasPrefix("!") ||
                line.hasPrefix("[") {
                continue
            }

            // Cosmetic syntax belongs to CosmeticCompiler.
            if ["##", "#@#", "#?#", "#$#", "#%#"]
                .contains(where: { line.contains($0) }) {
                skipped += 1
                continue
            }

            let exception = line.hasPrefix("@@")
            let body = exception
                ? String(line.dropFirst(2)) : line

            let parts = body.components(separatedBy: "$")

            guard parts.count <= 2,
                  let pattern = networkPattern(parts[0]) else {
                skipped += 1
                continue
            }

            var loadType: [String]? = nil
            var resources = Set<String>()
            var included = Set<String>()
            var excluded = Set<String>()
            var supported = true

            if parts.count == 2 {

                for option in parts[1].components(
                    separatedBy: ","
                ) {

                    if option == "third-party" {

                        if loadType == ["first-party"] {
                            supported = false
                            break
                        }

                        loadType = ["third-party"]

                    } else if option == "~third-party" ||
                              option == "first-party" {

                        if loadType == ["third-party"] {
                            supported = false
                            break
                        }

                        loadType = ["first-party"]

                    } else if let resource = resourceTypes[option],
                              option != "popup" {

                        resources.insert(resource)

                    } else if option.hasPrefix("domain=") {

                        let domains = option.dropFirst(7)
                            .components(separatedBy: "|")

                        for entry in domains {

                            let negative = entry.hasPrefix("~")

                            let name = (
                                negative
                                ? String(entry.dropFirst())
                                : entry
                            ).lowercased()

                            guard validDomain(name) else {
                                supported = false
                                break
                            }

                            let targets = [name, "*." + name]

                            if negative {
                                excluded.formUnion(targets)
                            } else {
                                included.formUnion(targets)
                            }
                        }

                    } else {
                        supported = false
                        break
                    }
                }
            }

            // WebKit does not support combining if-domain
            // and unless-domain in the same trigger.
            if !included.isEmpty && !excluded.isEmpty {
                supported = false
            }

            guard supported else {
                skipped += 1
                continue
            }

            let key = [
                String(exception),
                pattern,
                loadType?.joined(separator: ",") ?? "",
                resources.sorted().joined(separator: ","),
                included.sorted().joined(separator: ","),
                excluded.sorted().joined(separator: ",")
            ].joined(separator: ";")

            guard seen.insert(key).inserted else {
                continue
            }

            let rule = Rule(
                trigger: .init(
                    urlFilter: pattern,
                    loadType: loadType,
                    resourceType: resources.isEmpty
                        ? nil : resources.sorted(),
                    ifDomain: included.isEmpty
                        ? nil : included.sorted(),
                    unlessDomain: excluded.isEmpty
                        ? nil : excluded.sorted()
                ),
                action: .init(
                    type: exception
                        ? "ignore-previous-rules"
                        : "block"
                )
            )

            if exception {
                exceptions.append(rule)
            } else {
                blocks.append(rule)
            }
        }

        return Compilation(
            rules: blocks + exceptions,
            skipped: skipped
        )
    }
}


public enum URLSanitizer {
    public static func clean(_ url: URL) -> URL {
        guard var c = URLComponents(url: url, resolvingAgainstBaseURL: false), ["http", "https"].contains(c.scheme?.lowercased() ?? ""), let items = c.queryItems else { return url }
        // Preserve signed and authentication URLs rather than risking invalidation.
        let protected = ["signature", "sig", "token", "code", "state", "x-amz-signature", "x-goog-signature"]
        guard !items.contains(where: { protected.contains($0.name.lowercased()) }) else { return url }
        let filtered = items.filter { let n = $0.name.lowercased(); return !n.hasPrefix("utm_") && !["fbclid", "gclid", "msclkid", "dclid"].contains(n) }
        guard filtered.count != items.count else { return url }
        c.queryItems = filtered.isEmpty ? nil : filtered
        return c.url ?? url
    }
}
