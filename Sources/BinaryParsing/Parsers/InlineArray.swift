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
// Changed by rule.codes: formatted, without its comments, and split or adapted where needed.

@available(macOS 26, iOS 26, watchOS 26, tvOS 26, visionOS 26, *)
extension InlineArray where Element == UInt8 {
    @inlinable
    public init(parsing input: inout ParserSpan) throws(ParsingError) {
        let slice = try input._divide(atByteOffset: Self.count)
        self = unsafe slice.withUnsafeBytes { buffer in
            InlineArray { unsafe buffer[$0] }
        }
    }
}

@available(macOS 26, iOS 26, watchOS 26, tvOS 26, visionOS 26, *)
extension InlineArray where Element: ~Copyable {
    #if !$Embedded || compiler(>=6.4)
        @inlinable
        public init(
            parsing input: inout ParserSpan,
            parser: (inout ParserSpan) throws -> Element
        ) throws {
            self = try InlineArray { _ in
                try parser(&input)
            }
        }
    #endif

    @inlinable
    public init(
        parsing input: inout ParserSpan,
        parser: (inout ParserSpan) throws(ParsingError) -> Element
    ) throws(ParsingError) {
        self = try InlineArray { _ throws(ParsingError) in
            try parser(&input)
        }
    }
}
