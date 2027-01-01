import Foundation

public enum SiteProtection: String, Codable, Sendable {
    case enabled
    case disabled
}

public actor SitePolicyManager {

    public enum Failure: Error {
        case invalidHost
        case unsupportedURL
    }

    private let storage: URL
    private var policies: [String: SiteProtection] = [:]
    private var globalEnabled = true

    private struct Settings: Codable {
        let globalEnabled: Bool
        let policies: [String: SiteProtection]
    }

    public init(storage: URL) throws {

        self.storage = storage

        if FileManager.default.fileExists(atPath: storage.path) {

            let data = try Data(contentsOf: storage)

            let settings = try JSONDecoder().decode(
                Settings.self,
                from: data
            )

            self.globalEnabled = settings.globalEnabled
            self.policies = settings.policies
        }
    }

    public static func normalizeHost(
        _ host: String
    ) throws -> String {

        var normalized = host.lowercased()
            .trimmingCharacters(in: .whitespacesAndNewlines)

        if normalized.hasSuffix(".") {
            normalized.removeLast()
        }

        guard normalized.utf8.count <= 253,
              normalized.range(
                of: #"^[a-z0-9]([a-z0-9-]*[a-z0-9])?(\.[a-z0-9]([a-z0-9-]*[a-z0-9])?)*$"#,
                options: .regularExpression
              ) != nil else {
            throw Failure.invalidHost
        }

        return normalized
    }

    public func protection(
        for url: URL
    ) throws -> SiteProtection {

        guard let scheme = url.scheme?.lowercased(),
              ["http", "https"].contains(scheme),
              let host = url.host else {
            throw Failure.unsupportedURL
        }

        let normalized = try Self.normalizeHost(host)

        guard globalEnabled else {
            return .disabled
        }

        return policies[normalized] ?? .enabled
    }

    public func setProtection(
        _ protection: SiteProtection,
        for host: String
    ) throws {

        let normalized = try Self.normalizeHost(host)

        var updated = policies
        updated[normalized] = protection

        try persist(
            global: globalEnabled,
            policies: updated
        )

        policies = updated
    }

    public func resetProtection(
        for host: String
    ) throws {

        let normalized = try Self.normalizeHost(host)

        var updated = policies
        updated.removeValue(forKey: normalized)

        try persist(
            global: globalEnabled,
            policies: updated
        )

        policies = updated
    }

    public func setGlobalProtection(
        _ enabled: Bool
    ) throws {

        try persist(
            global: enabled,
            policies: policies
        )

        globalEnabled = enabled
    }

    public func allPolicies() -> [String: SiteProtection] {
        policies
    }

    public func isGloballyEnabled() -> Bool {
        globalEnabled
    }

    public func resetAll() throws {

        try persist(global: true, policies: [:])

        policies.removeAll()
        globalEnabled = true
    }

    private func persist(
        global: Bool,
        policies: [String: SiteProtection]
    ) throws {

        try FileManager.default.createDirectory(
            at: storage.deletingLastPathComponent(),
            withIntermediateDirectories: true
        )

        let encoder = JSONEncoder()

        encoder.outputFormatting = [
            .prettyPrinted,
            .sortedKeys
        ]

        let data = try encoder.encode(
            Settings(
                globalEnabled: global,
                policies: policies
            )
        )

        try data.write(to: storage, options: .atomic)
    }
}
