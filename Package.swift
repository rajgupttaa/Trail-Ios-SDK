// swift-tools-version:5.7
import PackageDescription

// Trail iOS SDK — native, no-code in-app onboarding for iOS apps.
// Talks to the same public API as the web SDK (/api/sdk/flows, /api/sdk/state,
// /api/ingest) and renders guides as native SwiftUI views.
let package = Package(
    name: "TrailSDK",
    platforms: [.iOS(.v15)],
    products: [
        .library(name: "TrailSDK", targets: ["TrailSDK"]),
    ],
    targets: [
        .target(name: "TrailSDK"),
        .testTarget(name: "TrailSDKTests", dependencies: ["TrailSDK"]),
    ]
)
