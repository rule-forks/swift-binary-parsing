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

class CodeBlockItemVisitor: SyntaxVisitor {
    init(bufferNames: [String]) {
        self.bufferNames = bufferNames
        super.init(viewMode: .sourceAccurate)
    }

    var bufferNames: [String]
    var itemListStack: [CodeBlockItemListSyntax] = []
    var statements:
        [CodeBlockItemListSyntax: (
            parent: CodeBlockItemListSyntax?, statements: [IdentifiedStatement]
        )] = [:]

    override func visit(
        _ node: CodeBlockItemListSyntax
    )
        -> SyntaxVisitorContinueKind
    {
        statements[node] = (itemListStack.last, [])
        itemListStack.append(node)
        return super.visit(node)
    }

    override func visitPost(_ node: CodeBlockItemListSyntax) {
        _ = itemListStack.popLast()
    }

    override func visit(_ node: CodeBlockItemSyntax) -> SyntaxVisitorContinueKind {
        if let itemListKey = itemListStack.last,
            let statementIndex = statements.index(forKey: itemListKey)
        {
            let statement = IdentifiedStatement(status: .other, statement: node)
            statements.values[statementIndex].statements.append(statement)
        }
        return super.visit(node)
    }
}
