import Foundation
import CryptoKit
import WebKit

public struct DatabaseSnapshot: Codable, Sendable {

    public let version: String
    public let createdAt: Date
    public let networkRules: Int
    public let cosmeticRules: Int
    public let checksums: [String: String]
}

@MainActor
public final class DatabaseManager {

    public enum Failure: Error {
        case updateInProgress
        case invalidDatabase
        case checksumMismatch
        case noActiveDatabase
    }

    private let root: URL
    private var updating = false

    public init(directory: URL) {
        self.root = directory
    }

    private var activeFile: URL {
        root.appendingPathComponent("active.json")
    }

    private var versions: URL {
        root.appendingPathComponent("versions")
    }

    public func update() async throws -> DatabaseSnapshot {

        guard !updating else {
            throw Failure.updateInProgress
        }

        updating = true

        defer {
            updating = false
        }

        let version = UUID().uuidString

        let staging = versions.appendingPathComponent(
            version,
            isDirectory: true
        )

        try FileManager.default.createDirectory(
            at: staging,
            withIntermediateDirectories: true
        )

        var committed = false

        defer {
            if !committed {
                try? FileManager.default.removeItem(at: staging)
            }
        }

        let updater = FilterUpdateManager(directory: staging)

        let results = try await updater.updateAll()

        let checksums = Dictionary(
            uniqueKeysWithValues: results.map {
                ($0.source.filename, $0.sha256)
            }
        )

        let source = try readFilters(
            from: staging,
            checksums: checksums
        )

        let network = Compiler.compile(source)
        let cosmetic = CosmeticCompiler.compile(source)

        guard network.rules.count >= 100,
              cosmetic.rules.count > 0 else {
            throw Failure.invalidDatabase
        }

        let protected = try ProtectedDatabase.prepare(source)

        // Validate against the actual native WebKit engine.
        let controller = WKUserContentController()
        let shield = PrivacyShield()

        let installed = try await shield.installPartitions(
            protected.database.partitions,
            on: controller
        )

        defer {
            shield.disable()
        }

        guard installed == protected.database.installedRuleCount else {
            throw Failure.invalidDatabase
        }

        try Task.checkCancellation()

        let snapshot = DatabaseSnapshot(
            version: version,
            createdAt: Date(),
            networkRules: network.rules.count,
            cosmeticRules: cosmetic.rules.count,
            checksums: checksums
        )

        let encoder = JSONEncoder()

        encoder.outputFormatting = [
            .prettyPrinted,
            .sortedKeys
        ]

        let data = try encoder.encode(snapshot)

        // Commit only after both databases pass validation.
        try data.write(to: activeFile, options: .atomic)

        committed = true

        return snapshot
    }

    public func activeSnapshot() throws -> DatabaseSnapshot {

        guard FileManager.default.fileExists(
            atPath: activeFile.path
        ) else {
            throw Failure.noActiveDatabase
        }

        let snapshot = try JSONDecoder().decode(
            DatabaseSnapshot.self,
            from: Data(contentsOf: activeFile)
        )

        guard UUID(uuidString: snapshot.version) != nil else {
            throw Failure.invalidDatabase
        }

        return snapshot
    }

    public func loadActive() throws -> UnifiedCompilation {

        let snapshot = try activeSnapshot()

        let directory = versions.appendingPathComponent(
            snapshot.version,
            isDirectory: true
        )

        let source = try readFilters(
            from: directory,
            checksums: snapshot.checksums
        )

        let compilation = UnifiedCompiler.compile(source)

        guard compilation.network.rules.count
                == snapshot.networkRules,
              compilation.cosmetic.rules.count
                == snapshot.cosmeticRules else {
            throw Failure.invalidDatabase
        }

        return compilation
    }


    public func loadProtected(
        enableNetwork: Bool = false
    ) throws -> ProtectedDatabase {

        let snapshot = try activeSnapshot()

        let directory = versions.appendingPathComponent(
            snapshot.version,
            isDirectory: true
        )

        let source = try readFilters(
            from: directory,
            checksums: snapshot.checksums
        )

        let result = try ProtectedDatabase.prepare(
            source,
            enableNetwork: enableNetwork
        )

        guard result.database.installedRuleCount > 0 else {
            throw Failure.invalidDatabase
        }

        return result
    }

    private func readFilters(
        from directory: URL,
        checksums: [String: String]
    ) throws -> String {

        var source = ""

        for filter in FilterSource.allCases {

            let file = directory.appendingPathComponent(
                filter.filename
            )

            let data = try Data(contentsOf: file)

            try FilterUpdateManager.validate(data)

            guard let expected = checksums[filter.filename],
                  FilterUpdateManager.checksum(data)
                    == expected else {
                throw Failure.checksumMismatch
            }

            guard let text = String(
                data: data,
                encoding: .utf8
            ) else {
                throw Failure.invalidDatabase
            }

            source += text + "\n"
        }

        return source
    }
}
