import Foundation
import WebKit

@MainActor
public final class DarkelfPrivacyController {

    public struct Status: Sendable {
        public let ready: Bool
        public let networkRules: Int
        public let cosmeticRules: Int
        public let totalRules: Int
        public let attachedControllers: Int
    }

    public enum Failure: Error {
        case databaseUnavailable
        case superseded
        case shuttingDown
    }

    @MainActor
    private final class Session {

        weak var controller: WKUserContentController?

        let shield = PrivacyShield()

        var url: URL?
        var revision: UInt64 = 0

        init(controller: WKUserContentController) {
            self.controller = controller
        }
    }

    private let database: DatabaseManager
    private let policies: SitePolicyManager
    private let directory: URL

    private var compilation: ProtectedDatabase?
    private var networkRequested = false

    private var sessions: [ObjectIdentifier: Session] = [:]

    private var scheduler: UpdateScheduler?
    private var shuttingDown = false

    public init(directory: URL) throws {

        self.directory = directory

        self.database = DatabaseManager(
            directory: directory.appendingPathComponent(
                "Database",
                isDirectory: true
            )
        )

        self.policies = try SitePolicyManager(
            storage: directory.appendingPathComponent(
                "site-policies.json"
            )
        )
    }

    public func initialize(
        bundledFilters: String? = nil,
        enableNetwork: Bool = false
    ) throws {

        networkRequested = enableNetwork

        if let active = try? database.loadProtected(
            enableNetwork: enableNetwork
        ) {

            compilation = active
            return
        }

        if let bundledFilters = bundledFilters {

            let result = try ProtectedDatabase.prepare(
                bundledFilters,
                enableNetwork: enableNetwork
            )

            guard result.database.installedRuleCount > 0 else {
                throw Failure.databaseUnavailable
            }

            compilation = result
            return
        }

        throw Failure.databaseUnavailable
    }

    @discardableResult
    public func attach(
        to controller: WKUserContentController,
        for url: URL
    ) async throws -> Int {

        guard !shuttingDown else {
            throw Failure.shuttingDown
        }

        guard compilation != nil else {
            throw Failure.databaseUnavailable
        }

        removeExpiredSessions()

        let key = ObjectIdentifier(controller)

        let session = sessions[key]
            ?? Session(controller: controller)

        sessions[key] = session

        session.url = url
        session.revision &+= 1

        let revision = session.revision

        let protection = try await policies.protection(
            for: url
        )

        try Task.checkCancellation()

        guard !shuttingDown,
              sessions[key] === session,
              session.revision == revision else {
            throw Failure.superseded
        }

        guard let compilation = compilation else {
            throw Failure.databaseUnavailable
        }

        guard protection == .enabled else {

            session.shield.disable()
            return 0
        }

        let installed = try await session.shield.installPartitions(
            compilation.database.partitions,
            on: controller,
            identity: compilation.identity
        )

        try Task.checkCancellation()

        guard !shuttingDown,
              sessions[key] === session,
              session.revision == revision else {
            throw Failure.superseded
        }

        return installed
    }

    public func detach(
        from controller: WKUserContentController
    ) {

        let key = ObjectIdentifier(controller)

        if let session = sessions.removeValue(forKey: key) {
            session.revision &+= 1
            session.shield.disable()
        }
    }

    public func setSiteProtection(
        _ enabled: Bool,
        for host: String
    ) async throws {

        try await policies.setProtection(
            enabled ? .enabled : .disabled,
            for: host
        )

        try await refreshSessions()
    }

    public func setGlobalProtection(
        _ enabled: Bool
    ) async throws {

        try await policies.setGlobalProtection(enabled)

        try await refreshSessions()
    }

    public func protection(
        for url: URL
    ) async throws -> SiteProtection {

        try await policies.protection(for: url)
    }

    public func sanitize(
        _ url: URL
    ) async throws -> URL {

        let protection = try await policies.protection(
            for: url
        )

        guard protection == .enabled else {
            return url
        }

        return URLSanitizer.clean(url)
    }

    @discardableResult
    public func updateFilters() async throws
        -> DatabaseSnapshot {

        guard !shuttingDown else {
            throw Failure.shuttingDown
        }

        let snapshot = try await database.update()

        guard !shuttingDown else {
            throw Failure.shuttingDown
        }

        compilation = try database.loadProtected(
            enableNetwork: networkRequested
        )

        try await refreshSessions()

        return snapshot
    }

    public func startAutomaticUpdates() async {

        guard !shuttingDown else {
            return
        }

        if scheduler == nil {

            scheduler = UpdateScheduler(
                stateFile: directory.appendingPathComponent(
                    "last-update.json"
                )
            ) { [weak self] in

                guard let self = self else {
                    return
                }

                _ = try await self.updateFilters()
            }
        }

        await scheduler?.start()
    }

    public func stopAutomaticUpdates() async {

        await scheduler?.stop()
    }

    public func updateStatus() async
        -> UpdateScheduler.Status? {

        await scheduler?.status()
    }

    public func installedRules(
        for controller: WKUserContentController
    ) -> Int {
        sessions[ObjectIdentifier(controller)]?
            .shield.installedRuleCount ?? 0
    }

    public func status() -> Status {

        removeExpiredSessions()

        return Status(
            ready: compilation != nil,
            networkRules: compilation?.database.network.reduce(0) {
                $0 + $1.rules.filter {
                    $0.action.type == "block"
                }.count
            } ?? 0,
            cosmeticRules: compilation?.database.cosmetic.reduce(0) {
                $0 + $1.rules.filter {
                    $0.action.type == "css-display-none"
                }.count
            } ?? 0,
            totalRules: compilation?.database.installedRuleCount ?? 0,
            attachedControllers: sessions.count
        )
    }

    public func shutdown() async {

        shuttingDown = true

        for session in sessions.values {
            session.revision &+= 1
            session.shield.disable()
        }

        sessions.removeAll()

        await stopAutomaticUpdates()
    }

    private func refreshSessions() async throws {

        removeExpiredSessions()

        let current = Array(sessions.values)

        for session in current {

            guard let controller = session.controller,
                  let url = session.url else {
                continue
            }

            guard !shuttingDown,
                  sessions[ObjectIdentifier(controller)] === session else {
                continue
            }

            do {
                _ = try await attach(
                    to: controller,
                    for: url
                )
            } catch Failure.superseded {
                continue
            } catch PrivacyShield.Failure.superseded {
                continue
            }
        }
    }

    private func removeExpiredSessions() {

        sessions = sessions.filter {
            $0.value.controller != nil
        }
    }
}
