import Foundation

enum Subscription {
    private static let supported: Set<String> = ["script", "first-party", "third-party"]
    private static func valid(_ host: String) -> Bool {
        host.contains(".") && !host.contains("..") && host.count <= 253
            && host.utf8.allSatisfy {
                (97...122).contains($0) || (48...57).contains($0) || $0 == 45 || $0 == 46
            }
    }
    static func parse(_ text: String) -> (String, Int)? {
        guard text.contains("[Adblock Plus") else { return nil }
        var rules = [[String: Any]]()
        var handled = Set<String>()
        var cosmetic = 0
        for raw in text.split(whereSeparator: { $0.isNewline }) {
            if rules.count >= 55000 { break }
            let line = raw.trimmingCharacters(in: .whitespacesAndNewlines)
            if line.count > 2048 || line.hasPrefix("!") || line.hasPrefix("@@") { continue }
            if line.hasPrefix("||") {
                appendNetworkRule(line, handled: &handled, rules: &rules)
            } else if cosmetic < 1200 && line.contains("##") {
                appendCosmeticRules(line, handled: &handled, rules: &rules, cosmetic: &cosmetic)
            }
        }
        guard !rules.isEmpty, let bytes = try? JSONSerialization.data(withJSONObject: rules),
            let json = String(data: bytes, encoding: .utf8)
        else { return nil }
        return (json, rules.count)
    }
    private static func appendNetworkRule(
        _ line: String, handled: inout Set<String>, rules: inout [[String: Any]]
    ) {
        let parts = line.dropFirst(2).split(separator: "$", maxSplits: 1)
        guard let first = parts.first, first.hasSuffix("^") else { return }
        let host = first.dropLast().lowercased()
        guard valid(host) else { return }
        var mods = Set<String>()
        if parts.count == 2 {
            mods = Set(parts[1].lowercased().split(separator: ",").map(String.init))
        }
        guard mods.isSubset(of: supported), handled.insert(line).inserted else { return }
        let domain = host.replacingOccurrences(of: ".", with: "\\.")
        var trigger: [String: Any] = [
            "url-filter": "^https?://([^/?#]+\\.)?" + domain + "([:/?#].*)?$",
            "unless-domain": ["*dw.com"]
        ]
        if mods.contains("script") { trigger["resource-type"] = ["script"] }
        if mods.contains("third-party") {
            trigger["load-type"] = ["third-party"]
        } else if mods.contains("first-party") {
            trigger["load-type"] = ["first-party"]
        }
        rules.append(["trigger": trigger, "action": ["type": "block"]])
    }
    private static func appendCosmeticRules(
        _ line: String, handled: inout Set<String>, rules: inout [[String: Any]],
        cosmetic: inout Int
    ) {
        let pieces = line.components(separatedBy: "##")
        guard pieces.count == 2, !pieces[0].contains("~") else { return }
        let selector = pieces[1].trimmingCharacters(in: .whitespaces)
        guard
            selector.range(
                of: #"^(?:[.#][A-Za-z_][\w-]*|\[(?:id|class|data-ad-slot|data-ad-unit|"#
                    + #"data-testid|aria-label)[\^*$~|]?=['"]?[A-Za-z0-9_ -]+['"]?\])$"#,
                options: .regularExpression) != nil,
            selector.range(
                of: "ad[-_]?slot|ad[-_]?container|ad[-_]?unit|adwrapper|"
                    + "adsbygoogle|banner[-_]?ad|div-gpt-ad|google_ads_iframe",
                options: [.regularExpression, .caseInsensitive]) != nil
        else { return }
        for token in pieces[0].split(separator: ",") {
            if cosmetic >= 1200 || rules.count >= 55000 { break }
            let host = token.lowercased().replacingOccurrences(of: "*.", with: "")
            guard valid(host), handled.insert(host + "##" + selector).inserted else { continue }
            let domain = host.replacingOccurrences(of: ".", with: "\\.")
            let trigger: [String: Any] = [
                "url-filter": "^https?://([^/]+\\.)?" + domain + "(:[0-9]+)?/",
                "unless-domain": ["*dw.com"]
            ]
            rules.append([
                "trigger": trigger, "action": ["type": "css-display-none", "selector": selector]
            ])
            cosmetic += 1
        }
    }
}
