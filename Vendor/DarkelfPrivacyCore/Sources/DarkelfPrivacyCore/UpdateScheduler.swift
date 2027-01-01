import Foundation

public actor UpdateScheduler {

    public struct Status: Sendable {
        public let running: Bool
        public let updating: Bool
        public let lastSuccess: Date?
        public let lastAttempt: Date?
        public let lastError: String?
    }

    public enum Failure: Error {
        case alreadyUpdating
    }

    private let interval: TimeInterval
    private let retryInterval: TimeInterval
    private let stateFile: URL

    private let operation:
        @Sendable () async throws -> Void

    private var task: Task<Void, Never>?
    private var updating = false

    private var lastSuccess: Date?
    private var lastAttempt: Date?
    private var lastError: String?

    public init(
        stateFile: URL,
        interval: TimeInterval = 86_400,
        retryInterval: TimeInterval = 1_800,
        operation: @escaping @Sendable () async throws -> Void
    ) {

        self.stateFile = stateFile
        self.interval = min(max(interval, 1), 604_800)
        self.retryInterval = min(max(retryInterval, 1), 86_400)
        self.operation = operation

        if let data = try? Data(contentsOf: stateFile) {
            self.lastSuccess = try? JSONDecoder()
                .decode(Date.self, from: data)
        }
    }

    public func start() {

        guard task == nil else {
            return
        }

        task = Task { [weak self] in

            while !Task.isCancelled {

                guard let delay = await self?.nextDelay() else {
                    return
                }

                if delay > 0 {
                    do {
                        try await Task.sleep(
                            nanoseconds: UInt64(
                                delay * 1_000_000_000
                            )
                        )
                    } catch {
                        return
                    }
                }

                guard !Task.isCancelled else {
                    return
                }

                do {
                    try await self?.updateNow()
                } catch {
                    // Failure recorded by updateNow().
                }
            }
        }
    }

    public func stop() {
        task?.cancel()
        task = nil
    }

    public func updateNow() async throws {

        guard !updating else {
            throw Failure.alreadyUpdating
        }

        updating = true
        lastAttempt = Date()

        defer {
            updating = false
        }

        do {

            try await operation()

            let completed = Date()

            try FileManager.default.createDirectory(
                at: stateFile.deletingLastPathComponent(),
                withIntermediateDirectories: true
            )

            let data = try JSONEncoder().encode(completed)

            try data.write(
                to: stateFile,
                options: .atomic
            )

            lastSuccess = completed
            lastError = nil

        } catch {

            lastError = String(describing: error)
            throw error
        }
    }

    private func nextDelay() -> TimeInterval {

        if updating {
            return retryInterval
        }

        if lastError != nil,
           let attempt = lastAttempt {

            return max(
                0,
                retryInterval - Date()
                    .timeIntervalSince(attempt)
            )
        }

        guard let success = lastSuccess else {
            return 0
        }

        return min(interval, max(
            0,
            interval - Date()
                .timeIntervalSince(success)
        ))
    }

    public func status() -> Status {

        Status(
            running: task != nil,
            updating: updating,
            lastSuccess: lastSuccess,
            lastAttempt: lastAttempt,
            lastError: lastError
        )
    }
}
