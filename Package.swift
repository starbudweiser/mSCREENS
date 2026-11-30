// swift-tools-version:5.10
import PackageDescription

let package = Package(
    name: "mSCREENS",
    platforms: [.macOS(.v14)],
    products: [.executable(name: "mSCREENS", targets: ["mSCREENS"])],
    targets: [
        // Logique pure (sans AppKit) : modèles, géométrie, profils, resynchronisation. Testable.
        .target(name: "mSCREENSCore"),
        .executableTarget(name: "mSCREENS", dependencies: ["mSCREENSCore"]),
        .testTarget(name: "mSCREENSCoreTests", dependencies: ["mSCREENSCore"]),
    ]
)
