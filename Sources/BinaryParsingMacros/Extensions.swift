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

extension MemberAccessExprSyntax {
    var typeName: String {
        var result = String(describing: self)
        if result.suffix(5) == ".self" {
            result.removeLast(5)
        }
        return result
    }
}

extension FreestandingMacroExpansionSyntax {
    func trailingClosure(orClosureArgument number: Int) -> ClosureExprSyntax? {
        trailingClosure
            ?? arguments.dropFirst(number).first?.expression.as(
                ClosureExprSyntax.self
            )
    }
}

extension FunctionCallExprSyntax {
    func trailingClosure(orClosureArgument number: Int) -> ClosureExprSyntax? {
        trailingClosure
            ?? arguments.dropFirst(number).first?.expression.as(
                ClosureExprSyntax.self
            )
    }
}

extension TokenKind {
    var identiferName: String? {
        switch self {
        case .identifier(let name): name
        default: nil
        }
    }
}

extension KeyPathExprSyntax {
    func propertyNames(afterTypeName typeName: String) -> [String]? {
        let typeNameParts = typeName.split(separator: ".")
        guard
            let rootName = root?.as(IdentifierTypeSyntax.self)?.name.tokenKind
                .identiferName,
            let typeRootName = typeNameParts.first,
            rootName == typeRootName
        else { return nil }

        let componentNames = components.compactMap { component in
            component.component
                .as(KeyPathPropertyComponentSyntax.self)?
                .declName.baseName.tokenKind.identiferName
        }
        guard componentNames.count == components.count
        else { return nil }

        var i = 0
        while i < componentNames.count && i + 1 < typeNameParts.count {
            defer { i += 1 }
            if componentNames[i] != typeNameParts[i + 1] {
                return nil
            }
        }
        if i < typeNameParts.count - 1 {
            return nil
        }

        return Array(componentNames.suffix(from: i))
    }
}
