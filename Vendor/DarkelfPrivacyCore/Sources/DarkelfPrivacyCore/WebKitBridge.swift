#if canImport(WebKit)

import Foundation
import WebKit
import CryptoKit

@MainActor
public final class PrivacyShield {

    private var active: [WKContentRuleList] = []
    private weak var owner: WKUserContentController?
    private var generation: UInt64 = 0

    private var installedIdentity: UUID?

    public private(set) var cacheHits: UInt64 = 0
    public private(set) var nativeInstallations: UInt64 = 0

    public private(set) var installedRuleCount = 0

    public var installedListCount: Int {
        active.count
    }

    public var isEnabled: Bool {
        !active.isEmpty
    }

    public init() {}

    public enum Failure: Error {
        case emptyResult
        case tooManyRules
        case superseded
    }

    @discardableResult
    public func install(
        _ compilation: Compilation,
        on controller: WKUserContentController
    ) async throws -> Int {

        generation &+= 1
        let currentGeneration = generation

        let partitions = try PartitionManager.partition(
            compilation
        )

        var prepared: [WKContentRuleList] = []

        for partition in partitions {

            try Task.checkCancellation()

            guard generation == currentGeneration else {
                throw Failure.superseded
            }

            let list = try await prepare(partition)
            prepared.append(list)
        }

        try Task.checkCancellation()

        guard generation == currentGeneration else {
            throw Failure.superseded
        }

        for list in active {
            owner?.remove(list)
        }

        for list in prepared {
            controller.add(list)
        }

        active = prepared
        owner = controller

        installedIdentity = nil
        nativeInstallations &+= 1

        installedRuleCount = prepared.isEmpty
            ? 0 : compilation.rules.count

        return installedRuleCount
    }


    @discardableResult
    public func installPartitions(
        _ partitions: [Compilation],
        on controller: WKUserContentController,
        identity: UUID? = nil
    ) async throws -> Int {

        generation &+= 1

        let currentGeneration = generation

        try Task.checkCancellation()

        if let identity = identity,
           installedIdentity == identity,
           owner === controller,
           !active.isEmpty {

            cacheHits &+= 1
            return installedRuleCount
        }

        var prepared: [WKContentRuleList] = []

        for partition in partitions {

            try Task.checkCancellation()

            guard generation == currentGeneration else {
                throw Failure.superseded
            }

            guard !partition.rules.isEmpty else {
                continue
            }

            let list = try await prepare(partition)

            prepared.append(list)
        }

        try Task.checkCancellation()

        guard generation == currentGeneration else {
            throw Failure.superseded
        }

        for list in active {
            owner?.remove(list)
        }

        for list in prepared {
            controller.add(list)
        }

        active = prepared
        owner = controller

        installedIdentity = identity
        nativeInstallations &+= 1

        installedRuleCount = partitions.reduce(0) {
            $0 + $1.rules.count
        }

        return installedRuleCount
    }

    private func prepare(
        _ compilation: Compilation
    ) async throws -> WKContentRuleList {

        guard compilation.rules.count <= 50_000 else {
            throw Failure.tooManyRules
        }

        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]

        let data = try encoder.encode(compilation.rules)
        let json = String(decoding: data, as: UTF8.self)

        let digest = SHA256.hash(data: data)
            .map { String(format: "%02x", $0) }
            .joined()

        let identifier = "darkelf-dpc-v2-" + digest
        let store = WKContentRuleListStore.default()!

        let cached: WKContentRuleList? =
            await withCheckedContinuation { continuation in
                store.lookUpContentRuleList(
                    forIdentifier: identifier
                ) { list, _ in
                    continuation.resume(returning: list)
                }
            }

        if let cached = cached {
            return cached
        }

        return try await withCheckedThrowingContinuation {
            continuation in

            store.compileContentRuleList(
                forIdentifier: identifier,
                encodedContentRuleList: json
            ) { list, error in

                if let error = error {
                    continuation.resume(throwing: error)
                } else if let list = list {
                    continuation.resume(returning: list)
                } else {
                    continuation.resume(
                        throwing: Failure.emptyResult
                    )
                }
            }
        }
    }

    public func disable() {

        generation &+= 1

        for list in active {
            owner?.remove(list)
        }

        active.removeAll()
        installedIdentity = nil
        owner = nil
        installedRuleCount = 0
    }
}

#endif
