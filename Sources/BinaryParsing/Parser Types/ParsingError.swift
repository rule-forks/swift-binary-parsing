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

public struct ParsingError: Swift.Error {
    public struct Status: Equatable, Sendable {
        enum RawValue {
            case insufficientData
            case invalidValue
            case userError
        }

        var rawValue: RawValue

        public static var insufficientData: Self {
            .init(rawValue: .insufficientData)
        }
        public static var invalidValue: Self {
            .init(rawValue: .invalidValue)
        }
        public static var userError: Self {
            .init(rawValue: .userError)
        }
    }

    public var status: Status

    var _location: Int

    public var location: Int? {
        _location >= 0 ? _location : nil
    }

    #if !$Embedded || compiler(>=6.4)
        public var userError: (any Swift.Error)?

        @usableFromInline
        init(
            status: Status,
            location: Int? = nil,
            userError: (any Swift.Error)? = nil
        ) {
            self.status = status
            self._location = location ?? -1
            self.userError = userError
        }
    #endif

    @usableFromInline
    init(status: Status, location: Int) {
        self.status = status
        self._location = location
    }

    @usableFromInline
    init(statusOnly status: Status) {
        self.status = status
        self._location = -1
    }
}

#if !$Embedded || compiler(>=6.4)
    extension ParsingError {
        public init(userError: any Swift.Error) {
            self = .init(status: .userError, userError: userError)
        }
    }
#endif

#if !$Embedded
    extension ParsingError: CustomStringConvertible {
        public var description: String {
            if let location {
                "\(status) at position \(location)"
            } else {
                "\(status) by a non-parsing operation"
            }
        }
    }

    extension ParsingError.Status: CustomStringConvertible {
        public var description: String {
            switch self.rawValue {
            case .insufficientData:
                "insufficient data"

            case .invalidValue:
                "invalid value"

            case .userError:
                "user error"
            }
        }
    }
#endif

#if !$Embedded || compiler(>=6.4)
    public typealias ThrownParsingError = any Swift.Error
#else
    public typealias ThrownParsingError = ParsingError
#endif
