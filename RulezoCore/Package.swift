// swift-tools-version:5.9
import PackageDescription
let package = Package(
    name: "RulezoCore",
    platforms: [.iOS(.v17), .tvOS(.v17), .macOS(.v14)],
    products: [.library(name: "RulezoCore", targets: ["RulezoCore"])],
    targets: [
        .target(name: "RulezoCore"),
        .testTarget(name: "RulezoCoreTests", dependencies: ["RulezoCore"]),
    ]
)
