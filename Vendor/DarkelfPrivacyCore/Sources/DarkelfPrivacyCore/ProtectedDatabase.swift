import Foundation

public struct ProtectedDatabase {

    public let identity = UUID()

    public let database: OptimizedDatabase
    public let networkRequested: Bool
    public let networkApproved: Bool
    public let reason: String

    public var networkActive: Bool {
        !database.network.isEmpty
    }

    public var cosmeticActive: Bool {
        !database.cosmetic.isEmpty
    }

    public static func prepare(
        _ input: String,
        enableNetwork: Bool = false
    ) throws -> ProtectedDatabase {

        guard enableNetwork else {

            return ProtectedDatabase(
                database: try OptimizedDatabase.compile(
                    input,
                    includeNetwork: false
                ),
                networkRequested: false,
                networkApproved: false,
                reason: "Network filtering not requested."
            )
        }

        let gate = NetworkCompatibilityGate.evaluate(input)

        let database = try OptimizedDatabase.compile(
            input,
            includeNetwork: gate.approved
        )

        return ProtectedDatabase(
            database: database,
            networkRequested: true,
            networkApproved: gate.approved,
            reason: gate.reason
        )
    }
}
