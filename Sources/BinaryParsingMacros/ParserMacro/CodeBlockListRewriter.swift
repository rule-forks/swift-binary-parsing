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

import SwiftSyntax

class CodeBlockListRewriter: SyntaxRewriter {
    struct State {
        var parsedBindings: [String] = []
        var statements: [CodeBlockItemListSyntax: [IdentifiedStatement]] = [:]
    }

    var state = State()
}
