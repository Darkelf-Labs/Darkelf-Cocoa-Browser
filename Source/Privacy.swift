import Foundation
import CryptoSwift
import CryptoKit

struct Profiles: Decodable {
    let names, backgrounds, css, signals, suffixes: [String]
    let colors: [[Int]]
}

// Cocoa's "PQ" feature is a local fingerprint seed and event chain.
// Neither a TLS protocol nor evidence that a remote site is trustworthy.
final class CocoaIdentity {
    private var root: [UInt8]
    private var previous = [UInt8](repeating: 0, count: 64)
    private var recent = [[UInt8]]()
    private(set) var counter = 0
    private(set) var repeats = 0
    private(set) var rotations = 0
    static func randomRoot() -> [UInt8] {
        var rng = SystemRandomNumberGenerator()
        return (0..<32).map { _ in UInt8.random(in: 0...255, using: &rng) }
    }
    static func digest(_ bytes: [UInt8]) -> [UInt8] {
        CryptoSwift.SHA3(variant: .sha256).calculate(for: bytes)
    }
    static func digestFile(_ data:Data) -> [UInt8] {
        CryptoSwift.SHA3(variant:.sha512).calculate(for:Array(data))
    }
    static func salt() -> [UInt8] { Array(digest(randomRoot()).prefix(16)) }
    init(root: [UInt8] = Array(CryptoKit.SHA256.hash(data: Data(CocoaIdentity.randomRoot())))) {
        self.root = root
    }
    private(set) lazy var bucket: UInt8 = CocoaIdentity.digest(root).last! & 31
    private(set) var fingerprint = ""
    private(set) var alternate = ""
    private(set) var lastChain = ""
    private static func hex(_ bytes: [UInt8]) -> String {
        bytes.map { String(format:"%02x",$0) }.joined()
    }
    func inspect(_ url: URL, firstParty: String, salt: [UInt8], tlsSummary: String = "") {
        let host = url.host?.lowercased() ?? ""
        let path = (URLComponents(url:url,resolvingAgainstBaseURL:true)?.percentEncodedPath ?? "").replacingOccurrences(of:"/+",with:"/",options:.regularExpression)
        let challenge = ["challenges.cloudflare.com","hcaptcha.com","www.google.com","www.gstatic.com"]
        guard url.scheme == "https", !challenge.contains(host), !host.hasSuffix(".hcaptcha.com"),
              !["/cdn-cgi/challenge-platform/","/cdn-cgi/turnstile/","/cdn-cgi/challenge/","/recaptcha/"].contains(where:{ path.hasPrefix($0) }) else { return }
        let saved = root
        // The reference implementation increments in both DarkelfNetworkPolicy.inspect and darkelf_pq_chain.
        counter += 1
        advance(url,salt:salt)
        lastChain = Self.hex(previous)
        fingerprint = ""
        alternate = ""
        let key = saved + Array((host + String(path.prefix(32)) + tlsSummary).utf8)
        if Self.digest(key)[0] & 1 == 1 {
            fingerprint = Self.hex(Array(CryptoSwift.SHA3(variant:.sha512).calculate(for:saved).prefix(32)))
            if !firstParty.isEmpty && !host.hasSuffix(firstParty) {
                let mode = Self.digest(saved + Array(host.utf8))[1] % 3
                if mode == 1 { alternate = String(fingerprint.prefix(8)) }
                else {
                    let text = mode == 0 ? fingerprint + host : host + fingerprint
                    alternate = Self.hex(Array(Self.digest(Array(text.utf8)).prefix(8)))
                }
            }
        }
        if counter != 0 {
            recent.append(previous)
            if recent.count > 200 { recent.removeFirst() }
        }
    }
    static func vectors(_ data: Data, extended: Bool) -> Bool {
        struct Row: Decodable { let step,counter:Int; let chain,canvas,fp,alt:String }
        guard compatible(), let rows = try? JSONDecoder().decode([Row].self,from:data), rows.count == 11 else { return false }
        let identity = CocoaIdentity(root:Array(UInt8(0)..<UInt8(32)))
        let fixed = Array(UInt8(0)..<UInt8(16))
        let urls = ["https://example.org/a//b?z=1&a=2#f","https://other.example/","https://example.org/?a=3&&b=4","https://example.org/one/two?q=hello%20world"]
        guard identity.canvas == "3f6598e37767513e3a5487a3de342619" else { return false }
        for i in 1...(extended ? 2502 : 8) {
            identity.inspect(URL(string:urls[(i-1)%4])!, firstParty:"example.org", salt:fixed)
            if let v = rows.first(where:{$0.step == i}) {
                guard identity.counter == v.counter, identity.lastChain == v.chain,
                      identity.canvas == v.canvas, identity.fingerprint == v.fp, identity.alternate == v.alt else { return false }
            }
        }
        return !extended || identity.rotations == 1
    }
    var canvas: String {
        var bytes = root
        bytes.append(contentsOf: [0, bucket])
        bytes.append(contentsOf: previous.prefix(16))
        return Self.digest(bytes).prefix(16).map { String(format: "%02x", $0) }.joined()
    }
    static func canonical(_ url: URL) -> String {
        guard let parts = URLComponents(url: url, resolvingAgainstBaseURL: true),
              let scheme = parts.scheme, let host = parts.host else { return url.absoluteString }
        var path = parts.percentEncodedPath.replacingOccurrences(of: "/+", with: "/", options: .regularExpression)
        if path.isEmpty { path = "/" }
        let query = (parts.percentEncodedQuery ?? "").split(separator: "&").sorted().joined(separator: "&")
        let port = parts.port.map { ":\($0)" } ?? ""
        return "\(scheme)://\(host)\(port)\(path)?\(query)"
    }
    func advance(_ url: URL, salt: [UInt8]) {
        counter += 1
        var input = root
        input.append(contentsOf: Self.canonical(url).utf8)
        input.append(contentsOf: previous)
        var number = UInt64(counter).bigEndian
        Swift.withUnsafeBytes(of: &number) { input.append(contentsOf: $0) }
        input.append(contentsOf: salt)
        previous = CryptoSwift.SHA3(variant: .sha512).calculate(for: input)
        if recent.contains(previous) { repeats += 1 }
        recent.append(previous)
        if recent.count > 200 { recent.removeFirst() }
        if counter > 5000 {
            root = Self.digest(root)
            recent.removeAll()
            counter = 0
            rotations += 1
        }
    }
    // Reference outputs from Darkelf Cocoa darkelf_pq.py, synthetic inputs only.
    static func compatible() -> Bool {
        let tab = CocoaIdentity(root: Array(UInt8(0)..<UInt8(32)))
        guard tab.bucket == 20, tab.canvas == "3f6598e37767513e3a5487a3de342619" else { return false }
        tab.advance(URL(string: "https://example.org/a//b?z=1&a=2#f")!, salt: Array(UInt8(0)..<UInt8(16)))
        let expected = "a3a5b886ca083466e3c14cc8a0e25fb29436dc364be6f4132ae4969256fb03a6db91c9f8a7b4d4d0b910bbd830f4238c65416070398a3485a146c3d339173567"
        return tab.previous.map { String(format: "%02x", $0) }.joined() == expected
            && tab.canvas == "a6a7417223366259c58fd291c74a5568"
    }
}

struct Monitor {
    private var tags = Set<String>()
    private var history = [String]()
    private var logins = [String:[TimeInterval]]()
    var fingerprintHints = 0, trackerHints = 0, authBursts = 0
    var distinct:Int { tags.count }
    var diversity:Int { Set(history).count }
    var risk:String {
        if diversity > 40 || distinct > 150 { return "High" }
        if diversity > 20 || distinct > 80 { return "Medium" }
        return "Low"
    }
    mutating func observe(_ tag:String) {
        guard !tag.isEmpty else { return }
        history.append(tag)
        if history.count > 200 { history.removeFirst() }
        if tags.insert(tag).inserted && tags.count > 500 { suspicious += 1 }
        if history.count >= 50 && Set(history.suffix(50)).count > 45 { suspicious += 1 }
    }
    var critical = 0, suspicious = 0, blocked = 0, staticHits = 0
    var events = 0, hints = 0, bursts = 0, upgrades = 0, changes = 0
    var certificates = [String:[UInt8]]()
    var window = [(TimeInterval,String)]()
    var recent = [TimeInterval]()
    var pauseUntil: TimeInterval = 0
    var remaining: Int { max(0, Int(ceil(pauseUntil - ProcessInfo.processInfo.systemUptime))) }
    mutating func inspect(_ url: URL, profiles: Profiles) {
        let now = ProcessInfo.processInfo.systemUptime
        let host = url.host?.lowercased() ?? ""
        events += 1
        window.removeAll { now - $0.0 > 60 }
        if window.count >= 800 { window.removeFirst() }
        window.append((now,host))
        let domains = Set(window.map { $0.1 }).count
        if (domains > 30 && window.count > 80) || (domains > 20 && window.count > 50 && window.count < domains * 2) { bursts += 1 }
        let path = url.path.lowercased().split(separator: "/").map(String.init)
        if profiles.suffixes.contains(where: { host.hasSuffix($0) }) || profiles.signals.contains(where: { path.contains($0) }) { hints += 1 }
        let raw = url.absoluteString.lowercased()
        let normalized = raw.removingPercentEncoding?.removingPercentEncoding ?? raw
        if ["fingerprint","canvas","webgl","audiofingerprint"].contains(where:{normalized.contains($0)}) { fingerprintHints += 1 }
        if ["login","signin","auth","session","sso","password"].contains(where:{ url.path.lowercased().contains($0) }) {
            var hits = (logins[host] ?? []).filter { now - $0 < 60 }
            hits.append(now)
            if hits.count > 10 { authBursts += 1 }
            logins[host] = Array(hits.suffix(60))
        }
        if raw.contains("%") || normalized.contains("../") || normalized.contains("\u{0}") { suspicious += 1 }
        if url.path.lowercased().contains("admin") { critical += 1 }
        if profiles.signals.contains(where:{ normalized.contains($0) }) { critical += 1 }
        if ["css","png","jpg","gif","woff","woff2","mp4","svg","webp","mp3"].contains(url.pathExtension.lowercased()) { staticHits += 1 }
        if critical >= 3 { pauseUntil = now + 120; critical = 0 }
        if domains > 60 && window.count > 150 {
            recent.removeAll { now - $0 > 60 }
            recent.append(now)
            if recent.count >= 3 {
                pauseUntil = now + 120
                recent.removeAll()
                window.removeAll()
            }
        }
    }
}

enum Subscription {
    static func parse(_ text:String) -> (String,Int)? {
        guard text.contains("[Adblock Plus") else { return nil }
        var rules = [[String:Any]]()
        var handled = Set<String>()
        var cosmetic = 0
        let supported:Set<String> = ["script","first-party","third-party"]
        func valid(_ s:String) -> Bool {
            s.contains(".") && !s.contains("..") && s.count <= 253 && s.utf8.allSatisfy { (97...122).contains($0) || (48...57).contains($0) || $0 == 45 || $0 == 46 }
        }
        for raw in text.split(whereSeparator:{$0.isNewline}) {
            if rules.count >= 55000 { break }
            let line = raw.trimmingCharacters(in:.whitespacesAndNewlines)
            if line.count > 2048 || line.hasPrefix("!") || line.hasPrefix("@@") { continue }
            if line.hasPrefix("||") {
                let parts = line.dropFirst(2).split(separator:"$",maxSplits:1)
                guard let first = parts.first, first.hasSuffix("^") else { continue }
                let host = first.dropLast().lowercased()
                guard valid(host) else { continue }
                var mods = Set<String>()
                if parts.count == 2 { mods = Set(parts[1].lowercased().split(separator:",").map(String.init)) }
                guard mods.isSubset(of:supported), handled.insert(line).inserted else { continue }
                let domain = host.replacingOccurrences(of:".",with:"\\.")
                var trigger:[String:Any] = ["url-filter":"^https?://([^/?#]+\\.)?"+domain+"([:/?#].*)?$","unless-domain":["*dw.com"]]
                if mods.contains("script") { trigger["resource-type"] = ["script"] }
                if mods.contains("third-party") { trigger["load-type"] = ["third-party"] }
                else if mods.contains("first-party") { trigger["load-type"] = ["first-party"] }
                rules.append(["trigger":trigger,"action":["type":"block"]])
            } else if cosmetic < 1200 && line.contains("##") {
                let pieces = line.components(separatedBy:"##")
                guard pieces.count == 2, !pieces[0].contains("~") else { continue }
                let selector = pieces[1].trimmingCharacters(in:.whitespaces)
                guard selector.range(of:#"^(?:[.#][A-Za-z_][\w-]*|\[(?:id|class|data-ad-slot|data-ad-unit|data-testid|aria-label)[\^*$~|]?=['"]?[A-Za-z0-9_ -]+['"]?\])$"#,options:.regularExpression) != nil,
                      selector.range(of:"ad[-_]?slot|ad[-_]?container|ad[-_]?unit|adwrapper|adsbygoogle|banner[-_]?ad|div-gpt-ad|google_ads_iframe",options:[.regularExpression,.caseInsensitive]) != nil else { continue }
                for token in pieces[0].split(separator:",") {
                    if cosmetic >= 1200 || rules.count >= 55000 { break }
                    let host = token.lowercased().replacingOccurrences(of:"*.",with:"")
                    guard valid(host), handled.insert(host+"##"+selector).inserted else { continue }
                    let domain = host.replacingOccurrences(of:".",with:"\\.")
                    let trigger:[String:Any] = ["url-filter":"^https?://([^/]+\\.)?"+domain+"(:[0-9]+)?/","unless-domain":["*dw.com"]]
                    rules.append(["trigger":trigger,"action":["type":"css-display-none","selector":selector]])
                    cosmetic += 1
                }
            }
        }
        guard !rules.isEmpty, let bytes = try? JSONSerialization.data(withJSONObject:rules),let json = String(data:bytes,encoding:.utf8) else { return nil }
        return (json,rules.count)
    }
}
