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

#if !$Embedded && canImport(FoundationEssentials)
    public import FoundationEssentials
#elseif !$Embedded && canImport(Foundation)
    public import Foundation
#endif

#if !$Embedded && (canImport(FoundationEssentials) || canImport(Foundation))
    extension Data {
        @inlinable
        public init(parsingRemainingBytes input: inout ParserSpan) {
            defer { _ = input.divide(atOffset: input.count) }
            self = unsafe input.withUnsafeBytes { buffer in
                unsafe Data(buffer)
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
                unsafe Data(buffer)
            }
        }
    }
#endif
