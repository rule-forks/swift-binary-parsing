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

enum Regexes {
}

extension Character {
    var requiresWhitespace: Bool {
        !(self.isPunctuation || self.isMathSymbol)
    }
}

extension String {
    func removingSingleLineComments() -> String {
        replacing(/\/\/.+?\n/, with: "")
    }

    func collapsingExtraWhitespace() -> String {
        var result = ""
        var lastRequiresWhitespace = false
        var i = startIndex
        while i < endIndex {
            if self[i].isWhitespace {
                guard
                    let nextNonWhitespace = self[i...].firstIndex(where: {
                        !$0.isWhitespace
                    })
                else { break }

                if lastRequiresWhitespace && self[nextNonWhitespace].requiresWhitespace {
                    result.append(" ")
                }
                i = nextNonWhitespace
                continue
            }

            result.append(self[i])
            lastRequiresWhitespace = self[i].requiresWhitespace
            formIndex(after: &i)
        }
        return result
    }

    func normalized() -> String {
        removingSingleLineComments()
            .collapsingExtraWhitespace()
    }
}

extension Regexes {
    nonisolated(unsafe)
        static let integerTypeRegex = /U?Int(?:8|16|32|64|)/

    nonisolated(unsafe)
        static let nonPlatformIntegerTypeRegex = /U?Int(?:8|16|32|64)/

    nonisolated(unsafe)
        static let parsingParameterRegex = /parsing(?:BigEndian|LittleEndian|)/

    nonisolated(unsafe)
        static let byteCountParserRegex = Regex {
            /.+try/.dotMatchesNewlines()
            One(.whitespace)

            integerTypeRegex
            "("
            Capture(parsingParameterRegex)
            ":&"
            Capture(OneOrMore(.word))
            ",byteCount:"
            Capture(OneOrMore(.digit))

            Optionally {
                /,endianness:\.?/
                OneOrMore(.word)
            }
            ")"
        }

    nonisolated(unsafe)
        static let storedAsParserRegex = Regex {
            /.+try/.dotMatchesNewlines()
            One(.whitespace)

            integerTypeRegex
            "("
            Capture("parsing")
            ":&"
            Capture(OneOrMore(.word))
            #/,storedAs(?:BigEndian|LittleEndian|):/#
            Capture(nonPlatformIntegerTypeRegex)
            ".self"

            Optionally {
                /,endianness:\.?/
                OneOrMore(.word)
            }
            ")"
        }

    nonisolated(unsafe)
        static let directLoadParserRegex = Regex {
            /.+try/.dotMatchesNewlines()
            One(.whitespace)

            Capture(Regexes.nonPlatformIntegerTypeRegex)
            "("
            Capture(parsingParameterRegex)
            ":&"
            Capture(OneOrMore(.word))

            Optionally {
                /,endianness:\.?/
                OneOrMore(.word)
            }
            ")"
        }
}
