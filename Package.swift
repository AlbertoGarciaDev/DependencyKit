// swift-tools-version: 6.0
//
//  Package.swift
//  DependencyKit
//
//  Created by Alberto Garcia Paul on 02/07/26.
//

import PackageDescription

let package = Package(
    name: "DependencyKit",
    platforms: [
        .iOS(.v18),
        .macOS(.v15),
        .watchOS(.v11),
        .tvOS(.v18),
        .visionOS(.v2)
    ],
    products: [
        .library(name: "DependencyKit", targets: ["DependencyKit"]),
        .library(name: "DependencyKitUI", targets: ["DependencyKitUI"]),
        .library(name: "DependencyKitTesting", targets: ["DependencyKitTesting"])
    ],
    dependencies: [
        .package(url: "https://github.com/apple/swift-docc-plugin", from: "1.4.0")
    ],
    targets: [
        .target(
            name: "DependencyKit",
            path: "Sources/DependencyKit",
            swiftSettings: [.swiftLanguageMode(.v6)]
        ),
        .target(
            name: "DependencyKitUI",
            dependencies: ["DependencyKit"],
            path: "Sources/DependencyKitUI",
            swiftSettings: [.swiftLanguageMode(.v6)]
        ),
        .target(
            name: "DependencyKitTesting",
            dependencies: ["DependencyKit"],
            path: "Sources/DependencyKitTesting",
            swiftSettings: [.swiftLanguageMode(.v6)]
        ),
        .testTarget(
            name: "DependencyKitTests",
            dependencies: ["DependencyKit", "DependencyKitTesting"],
            path: "Tests/DependencyKitTests"
        ),
        .testTarget(
            name: "DependencyKitUITests",
            dependencies: ["DependencyKitUI", "DependencyKitTesting"],
            path: "Tests/DependencyKitUITests"
        ),
        .testTarget(
            name: "DependencyKitTestingTests",
            dependencies: ["DependencyKit", "DependencyKitTesting"],
            path: "Tests/DependencyKitTestingTests"
        )
    ]
)
