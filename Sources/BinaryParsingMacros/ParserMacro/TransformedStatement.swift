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

import RegexBuilder
import SwiftDiagnostics
import SwiftParser
import SwiftSyntax
import SwiftSyntaxBuilder
import SwiftSyntaxMacros

enum TransformedStatement {
    case transformed(
        size: StatementSize,
        original: CodeBlockItemSyntax,
        replacement: CodeBlockItemSyntax
    )
    case disqualifying(CodeBlockItemSyntax)
    case innocuous(CodeBlockItemSyntax)
}

extension TransformedStatement {

    var isDisqualifying: Bool {
        switch self {
        case .disqualifying: true
        case .transformed, .innocuous: false
        }
    }

    var integerSize: Int? {
        switch self {
        case .transformed(size: .literal(let value), original: _, replacement: _):
            value

        default:
            nil
        }
    }

    var stringSize: String? {
        switch self {
        case .transformed(size: .variable(let name), original: _, replacement: _):
            name

        default:
            nil
        }
    }

    var tranformedOrOriginal: CodeBlockItemSyntax {
        switch self {
        case .transformed(size: _, original: _, replacement: let statement),
            .disqualifying(let statement), .innocuous(let statement):
            statement
        }
    }

    var original: CodeBlockItemSyntax {
        switch self {
        case .transformed(size: _, original: let statement, replacement: _),
            .disqualifying(let statement), .innocuous(let statement):
            statement
        }
    }
}
