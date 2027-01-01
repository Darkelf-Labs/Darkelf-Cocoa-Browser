// swift-tools-version: 5.9
import PackageDescription
let package = Package(name: "DarkelfPrivacyCore", platforms: [.macOS(.v13)], products: [.library(name: "DarkelfPrivacyCore", type: .static, targets: ["DarkelfPrivacyCore"])], targets: [.target(name: "DarkelfPrivacyCore"), .testTarget(name: "DarkelfPrivacyCoreTests", dependencies: ["DarkelfPrivacyCore"])])
