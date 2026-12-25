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

extension Array where Element == UInt8 {
    @inlinable
    public init(parsingRemainingBytes input: inout ParserSpan) {
        defer { _ = input.divide(atOffset: input.count) }
        self = unsafe input.withUnsafeBytes { buffer in
            unsafe Array(buffer)
        }
    }

    @inlinable
    public init(
        parsing input: inout ParserSpan,
        byteCount: Int
    )
        throws(ParsingError)
    {
        let slice = try input._divide(atByteOffset: byteCount)
        self = unsafe slice.withUnsafeBytes { buffer in
            unsafe Array(buffer)
        }
    }
}

extension Array {
    #if !$Embedded || compiler(>=6.4)
        @inlinable
        public init(
            parsing input: inout ParserSpan,
            count: some FixedWidthInteger,
            parser: (inout ParserSpan) throws -> Element
        ) throws {
            guard let count = Int(exactly: count), count >= 0 else {
                throw ParsingError(statusOnly: .invalidValue)
            }
            self = []
            self.reserveCapacity(count)
            for _ in 0..<count {
                try self.append(parser(&input))
            }
        }
    #endif

    @inlinable
    public init(
        parsing input: inout ParserSpan,
        count: Int,
        parser: (inout ParserSpan) throws(ParsingError) -> Element
    ) throws(ParsingError) {
        guard count >= 0 else {
            throw ParsingError(statusOnly: .invalidValue)
        }
        self = []
        self.reserveCapacity(count)
        for _ in 0..<count {
            try self.append(parser(&input))
        }
    }

    @inlinable
    public init<E>(
        parsingAll input: inout ParserSpan,
        parser: (inout ParserSpan) throws(E) -> Element
    ) throws(E) {
        self = []
        while !input.isEmpty {
            try self.append(parser(&input))
        }
    }
}
