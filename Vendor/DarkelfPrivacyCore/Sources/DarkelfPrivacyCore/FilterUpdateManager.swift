import Foundation
import CryptoKit

public enum FilterSource: String, CaseIterable, Sendable {

    case easylist
    case easyprivacy

    public var filename: String {
        rawValue + ".txt"
    }

    public var url: URL {
        URL(
            string: "https://easylist.to/easylist/" + filename
        )!
    }
}

public struct FilterUpdateResult: Sendable {

    public let source: FilterSource
    public let bytes: Int
    public let sha256: String
    public let changed: Bool
    public let updatedAt: Date
}

public actor FilterUpdateManager {

    public enum Failure: Error {
        case invalidResponse
        case invalidOrigin
        case invalidSize
        case invalidEncoding
        case invalidFilterDatabase
    }

    private let directory: URL
    private let session: URLSession

    private let maximumBytes = 20 * 1024 * 1024

    public init(directory: URL) {

        self.directory = directory

        let configuration = URLSessionConfiguration.ephemeral

        configuration.timeoutIntervalForRequest = 30
        configuration.timeoutIntervalForResource = 120
        configuration.httpShouldSetCookies = false
        configuration.httpCookieStorage = nil
        configuration.urlCache = nil

        self.session = URLSession(
            configuration: configuration
        )
    }

    public static func checksum(_ data: Data) -> String {

        SHA256.hash(data: data)
            .map { String(format: "%02x", $0) }
            .joined()
    }

    public static func validate(_ data: Data) throws {

        guard data.count >= 1024,
              data.count <= 20 * 1024 * 1024 else {
            throw Failure.invalidSize
        }

        guard let text = String(
            data: data,
            encoding: .utf8
        ) else {
            throw Failure.invalidEncoding
        }

        guard text.hasPrefix("[Adblock"),
              !text.contains("\0") else {
            throw Failure.invalidFilterDatabase
        }

        let compilation = Compiler.compile(text)

        guard compilation.rules.count >= 100 else {
            throw Failure.invalidFilterDatabase
        }
    }

    public func update(
        _ source: FilterSource
    ) async throws -> FilterUpdateResult {

        let (stream, response) = try await session.bytes(
            from: source.url
        )

        guard let http = response as? HTTPURLResponse,
              http.statusCode == 200 else {
            throw Failure.invalidResponse
        }

        guard http.url?.scheme == "https",
              http.url?.host == source.url.host else {
            throw Failure.invalidOrigin
        }

        guard response.expectedContentLength
                <= Int64(maximumBytes) else {
            throw Failure.invalidSize
        }

        var data = Data()

        for try await byte in stream {

            guard data.count < maximumBytes else {
                throw Failure.invalidSize
            }

            data.append(byte)
        }

        try Self.validate(data)

        let digest = Self.checksum(data)

        try FileManager.default.createDirectory(
            at: directory,
            withIntermediateDirectories: true
        )

        let destination = directory.appendingPathComponent(
            source.filename
        )

        let previous = try? Data(contentsOf: destination)

        let changed = previous.map {
            Self.checksum($0) != digest
        } ?? true

        if changed {
            try data.write(
                to: destination,
                options: .atomic
            )
        }

        return FilterUpdateResult(
            source: source,
            bytes: data.count,
            sha256: digest,
            changed: changed,
            updatedAt: Date()
        )
    }

    public func updateAll() async throws
        -> [FilterUpdateResult] {

        var results: [FilterUpdateResult] = []

        for source in FilterSource.allCases {
            results.append(try await update(source))
        }

        return results
    }
}
