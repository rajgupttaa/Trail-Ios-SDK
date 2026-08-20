// swift-tools-version:5.7
import PackageDescription

// Wakeline iOS SDK — native, no-code in-app onboarding for iOS apps.
// Talks to the same public API as the web SDK (/api/sdk/flows, /api/sdk/state,
// /api/ingest) and renders guides as native SwiftUI views.
let package = Package(
    name: "WakelineSDK",
    platforms: [.iOS(.v15)],
    products: [
        .library(name: "WakelineSDK", targets: ["WakelineSDK"]),
    ],
    targets: [
        .target(name: "WakelineSDK"),
        .testTarget(name: "WakelineSDKTests", dependencies: ["WakelineSDK"]),
    ]
)
