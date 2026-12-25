// swift-tools-version: 6.4
// ===----------------------------------------------------------------------===//
//
// This source file is part of the Swift Binary Parsing open source project
//
// Copyright (c) 2025 Apple Inc. and the Swift project authors
// Licensed under Apache License v2.0 with Runtime Library Exception
//
// See https://swift.org/LICENSE.txt for license information
//
// ===----------------------------------------------------------------------===//

// Changed by rule.codes: the manifest of a fork over rule.codes' packages.

import CompilerPluginSupport
import Foundation
import PackageDescription

let package = Package(
    name: "apple-swift-binary-parsing",
    platforms: [
        .macOS(.v27), .iOS(.v27), .watchOS(.v27), .tvOS(.v27), .visionOS(.v27),
    ],
    products: [
        .library(name: "BinaryParsing", targets: ["BinaryParsing"])
    ],
    dependencies: [
        .package(
            url: "https://github.com/rule-codes/binary",
            branch: "main",
            traits: ["Cursor", "LEB128"]
        ),
        .package(url: "https://github.com/rule-codes/byte", branch: "main"),
        .package(url: "https://github.com/rule-codes/cardinal", branch: "main"),
        .package(url: "https://github.com/rule-codes/ordinal", branch: "main"),
        .package(
            url: "https://github.com/swiftlang/swift-syntax.git",
            "603.0.0"..<"605.0.0"
        ),
        .package(
            url: "https://github.com/rule-forks/pointfreeco-swift-macro-testing",
            branch: "main"
        ),
    ],
    targets: [
        .target(
            name: "BinaryParsing",
            dependencies: [
                .target(name: "BinaryParsingMacros"),
                .product(name: "Binary", package: "binary"),
                .product(name: "Byte", package: "byte"),
                .product(name: "Cardinal", package: "cardinal"),
                .product(name: "Ordinal", package: "ordinal"),
            ],
            swiftSettings: [
                .enableExperimentalFeature("Lifetimes"),
                .strictMemorySafety(),
                .treatWarning("StrictMemorySafety", as: .error),
            ]
        ),
        .macro(
            name: "BinaryParsingMacros",
            dependencies: [
                .product(name: "SwiftSyntax", package: "swift-syntax"),
                .product(name: "SwiftSyntaxMacros", package: "swift-syntax"),
                .product(name: "SwiftSyntaxBuilder", package: "swift-syntax"),
                .product(name: "SwiftCompilerPlugin", package: "swift-syntax"),
            ],
            swiftSettings: [
                .enableUpcomingFeature("MemberImportVisibility")
            ]
        ),
        .target(
            name: "ParserTest",
            dependencies: [.target(name: "BinaryParsing")],
            path: "Examples",
            swiftSettings: [
                .enableExperimentalFeature("Lifetimes")
            ]
        ),
        .testTarget(
            name: "BinaryParsingTests",
            dependencies: [
                .target(name: "BinaryParsing")
            ],
            swiftSettings: [
                .enableUpcomingFeature("MemberImportVisibility"),
                .enableExperimentalFeature("Lifetimes"),
            ]
        ),
        .testTarget(
            name: "ExampleParserTests",
            dependencies: [
                .target(name: "BinaryParsing"),
                .target(name: "ParserTest"),
                .target(name: "TestData"),
            ]
        ),
        .testTarget(
            name: "BinaryParsingMacrosTests",
            dependencies: [
                .target(name: "BinaryParsingMacros"),
                .product(name: "SwiftSyntax", package: "swift-syntax"),
                .product(name: "SwiftSyntaxMacros", package: "swift-syntax"),
                .product(name: "SwiftSyntaxMacroExpansion", package: "swift-syntax"),
                .product(name: "SwiftCompilerPlugin", package: "swift-syntax"),
                .product(
                    name: "MacroTesting",
                    package: "pointfreeco-swift-macro-testing"
                ),
            ],
            swiftSettings: [
                .enableUpcomingFeature("MemberImportVisibility")
            ]
        ),

        .target(
            name: "TestData",
            resources: [.copy("Data")]
        ),
    ]
)

// MARK: Embedded overrides

if isSet("ENABLE_EMBEDDED") {
    package.products += [
        .library(name: "BinaryParsingEmbedded", targets: ["BinaryParsingEmbedded"])
    ]

    package.targets += [
        .target(
            name: "BinaryParsingEmbedded",
            dependencies: [
                .target(name: "BinaryParsingMacros"),
                .product(name: "Binary", package: "binary"),
                .product(name: "Byte", package: "byte"),
                .product(name: "Cardinal", package: "cardinal"),
                .product(name: "Ordinal", package: "ordinal"),
            ],
            swiftSettings: [
                .enableExperimentalFeature("Embedded"),
                .enableExperimentalFeature("Lifetimes"),
                .strictMemorySafety(),
            ]
        ),
        .executableTarget(
            name: "EmbeddedExample",
            dependencies: [.target(name: "BinaryParsingEmbedded")],
            path: "EmbeddedExample",
            swiftSettings: [
                .enableExperimentalFeature("Embedded")
            ]
        ),
    ]
}

func isSet(_ key: String) -> Bool {
    ProcessInfo.processInfo.environment[key] != nil
}

// The examples and their data are what the original's tests read: they keep the original's settings.
for target in package.targets where ![.system, .binary, .plugin, .macro, .test].contains(target.type) {
    target.swiftSettings =
        (target.swiftSettings ?? []) + [
            .strictMemorySafety(),
            .enableUpcomingFeature("ExistentialAny"),
            .enableUpcomingFeature("InternalImportsByDefault"),
            .enableUpcomingFeature("MemberImportVisibility"),
            .enableUpcomingFeature("NonisolatedNonsendingByDefault"),
            .enableUpcomingFeature("InferIsolatedConformances"),
            .enableExperimentalFeature("Lifetimes"),
            .treatAllWarnings(as: .error),
        ]
}

// The examples and their data are what the original's tests read: they keep the original's settings.
for target in package.targets where ["ParserTest", "TestData"].contains(target.name) {
    target.swiftSettings = [.enableExperimentalFeature("Lifetimes")]
}
