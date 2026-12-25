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
// Changed by rule.codes: reads through rule.codes' byte reader, formatted and without its comments.

public import Binary

extension ParserSpan {
    @inlinable
    public func _checkCount(minimum: Int) throws(ParsingError) {
        guard count >= minimum else {
            throw ParsingError(
                status: .insufficientData,
                location: startPosition
            )
        }
    }
}

extension FixedWidthInteger {
    @_alwaysEmitIntoClient
    init(_throwing other: some FixedWidthInteger) throws(ParsingError) {
        guard let newValue = Self(exactly: other) else {
            throw ParsingError(
                status: .invalidValue,
                location: 0
            )
        }
        self = newValue
    }
}

extension FixedWidthInteger where Self: BitwiseCopyable {
    @unsafe
    @inlinable
    init(
        _unchecked _: Void,
        _parsingBigEndian input: inout ParserSpan
    ) {
        self = unsafe input.consumeUnchecked(type: Self.self).bigEndian
    }

    @inlinable
    init(
        _parsingBigEndian input: inout ParserSpan
    ) throws(ParsingError) {
        try input._checkCount(minimum: MemoryLayout<Self>.size)
        unsafe self.init(_unchecked: (), _parsingBigEndian: &input)
    }

    @unsafe
    @inlinable
    init(
        _unchecked _: Void,
        _parsingLittleEndian input: inout ParserSpan
    ) {
        self = unsafe input.consumeUnchecked(type: Self.self).littleEndian
    }

    @inlinable
    init(_parsingLittleEndian input: inout ParserSpan) throws(ParsingError) {
        try input._checkCount(minimum: MemoryLayout<Self>.size)
        unsafe self.init(_unchecked: (), _parsingLittleEndian: &input)
    }

    @unsafe
    @inlinable
    init(
        _unchecked _: Void,
        _parsingSigned input: inout ParserSpan,
        endianness: Endianness,
        paddingCount: Int
    ) throws(ParsingError) {
        assert(paddingCount >= 0)

        func consumePadding(count: Int) throws(ParsingError) -> UInt8 {
            assert(count > 0)
            var paddingBuffer = input.divide(atOffset: count)
            let first = unsafe paddingBuffer.consumeUnchecked(type: UInt8.self)
            for _ in 1..<count {
                guard unsafe first == paddingBuffer.consumeUnchecked() else {
                    throw ParsingError(
                        status: .invalidValue,
                        location: paddingBuffer.startPosition
                    )
                }
            }
            return first
        }

        var byteExtension: UInt8?
        if endianness.isBigEndian && paddingCount > 0 {
            byteExtension = try consumePadding(count: paddingCount)
        }

        let result =
            unsafe endianness.isBigEndian
            ? Self(_unchecked: (), _parsingBigEndian: &input)
            : Self(_unchecked: (), _parsingLittleEndian: &input)

        if !endianness.isBigEndian && paddingCount > 0 {
            byteExtension = try consumePadding(count: paddingCount)
        }

        let isNegative = (result < 0)
        let byteExtensionIsPositive =
            switch byteExtension {
            case nil, 0xff:
                false

            case 0:
                true

            default:
                throw ParsingError(status: .invalidValue, location: input.startPosition)
            }

        if isNegative && byteExtensionIsPositive {
            throw ParsingError(
                status: .invalidValue,
                location: input.startPosition
            )
        }

        self = result
    }

    @unsafe
    @inlinable
    init(
        _unchecked _: Void,
        _parsingUnsigned input: inout ParserSpan,
        endianness: Endianness,
        paddingCount: Int
    ) throws(ParsingError) {
        assert(paddingCount >= 0)

        func consumeZeroPadding() throws(ParsingError) {
            var paddingBuffer = input.divide(atOffset: paddingCount)
            for _ in 0..<paddingCount {
                guard unsafe 0 == paddingBuffer.consumeUnchecked(type: UInt8.self)
                else {
                    throw ParsingError(
                        status: .invalidValue,
                        location: paddingBuffer.startPosition
                    )
                }
            }
        }

        if endianness.isBigEndian {
            try consumeZeroPadding()
            self =
                unsafe endianness.isBigEndian
                ? Self(_unchecked: (), _parsingBigEndian: &input)
                : Self(_unchecked: (), _parsingLittleEndian: &input)
        } else {
            self =
                unsafe endianness.isBigEndian
                ? Self(_unchecked: (), _parsingBigEndian: &input)
                : Self(_unchecked: (), _parsingLittleEndian: &input)
            try consumeZeroPadding()
        }
    }

    @unsafe
    @inlinable
    init(
        _unchecked _: Void,
        _parsing input: inout ParserSpan,
        endianness: Endianness,
        byteCount: Int
    ) throws(ParsingError) {
        let paddingCount = byteCount - MemoryLayout<Self>.size
        if paddingCount < 0 {
            self =
                byteCount == 0
                ? 0
                : unsafe input._load(
                    Self.self,
                    byteCount: byteCount,
                    endianness: endianness.isBigEndian ? .big : .little
                )
        } else {
            self =
                try unsafe Self.isSigned
                ? Self(
                    _unchecked: (),
                    _parsingSigned: &input,
                    endianness: endianness,
                    paddingCount: paddingCount
                )
                : Self(
                    _unchecked: (),
                    _parsingUnsigned: &input,
                    endianness: endianness,
                    paddingCount: paddingCount
                )
        }
    }

    @inlinable
    init(
        _parsing input: inout ParserSpan,
        endianness: Endianness,
        byteCount: Int
    ) throws(ParsingError) {
        guard byteCount > 0 else {
            throw ParsingError(
                status: .invalidValue,
                location: input.startPosition
            )
        }
        try input._checkCount(minimum: byteCount)
        unsafe try self.init(
            _unchecked: (),
            _parsing: &input,
            endianness: endianness,
            byteCount: byteCount
        )
    }
}

extension MultiByteInteger {
    @unsafe
    @inlinable
    public init(_unchecked _: Void, parsingBigEndian input: inout ParserSpan) {
        unsafe self.init(_unchecked: (), _parsingBigEndian: &input)
    }

    @inlinable
    public init(parsingBigEndian input: inout ParserSpan) throws(ParsingError) {
        try self.init(_parsingBigEndian: &input)
    }

    @unsafe
    @inlinable
    public init(_unchecked _: Void, parsingLittleEndian input: inout ParserSpan) {
        unsafe self.init(_unchecked: (), _parsingLittleEndian: &input)
    }

    @inlinable
    public init(parsingLittleEndian input: inout ParserSpan) throws(ParsingError) {
        try self.init(_parsingLittleEndian: &input)
    }

    @unsafe
    @inlinable
    public init(
        _unchecked _: Void,
        parsing input: inout ParserSpan,
        endianness: Endianness
    ) {
        self =
            unsafe endianness.isBigEndian
            ? Self(_unchecked: (), _parsingBigEndian: &input)
            : Self(_unchecked: (), _parsingLittleEndian: &input)
    }

    @inlinable
    public init(
        parsing input: inout ParserSpan,
        endianness: Endianness
    )
        throws(ParsingError)
    {
        self =
            try endianness.isBigEndian
            ? Self(_parsingBigEndian: &input)
            : Self(_parsingLittleEndian: &input)
    }
}

extension SingleByteInteger {
    @unsafe
    @inlinable
    public init(_unchecked _: Void, parsing input: inout ParserSpan) {
        self = unsafe input.consumeUnchecked(type: Self.self)
    }

    @inlinable
    public init(parsing input: inout ParserSpan) throws(ParsingError) {
        guard !input.isEmpty else {
            throw ParsingError(
                status: .insufficientData,
                location: input.startPosition
            )
        }
        unsafe self.init(_unchecked: (), parsing: &input)
    }

    @unsafe
    @available(
        *,
        deprecated,
        message: "This initializer should only be used for performance testing."
    )
    @inlinable
    public init(parsingUnchecked input: inout ParserSpan) throws(ParsingError) {
        self = unsafe input.consumeUnchecked(type: Self.self)
    }
}

extension FixedWidthInteger where Self: BitwiseCopyable {
    @unsafe
    @inlinable
    public init(
        _unchecked _: Void,
        parsingBigEndian input: inout ParserSpan,
        byteCount: Int
    ) throws(ParsingError) {
        unsafe try self.init(
            _unchecked: (),
            _parsing: &input,
            endianness: .big,
            byteCount: byteCount
        )
    }

    @inlinable
    public init(
        parsingBigEndian input: inout ParserSpan,
        byteCount: Int
    )
        throws(ParsingError)
    {
        try self.init(_parsing: &input, endianness: .big, byteCount: byteCount)
    }

    @unsafe
    @inlinable
    public init(
        _unchecked _: Void,
        parsingLittleEndian input: inout ParserSpan,
        byteCount: Int
    ) throws(ParsingError) {
        unsafe try self.init(
            _unchecked: (),
            _parsing: &input,
            endianness: .little,
            byteCount: byteCount
        )
    }

    @inlinable
    public init(
        parsingLittleEndian input: inout ParserSpan,
        byteCount: Int
    )
        throws(ParsingError)
    {
        try self.init(_parsing: &input, endianness: .little, byteCount: byteCount)
    }

    @unsafe
    @inlinable
    public init(
        _unchecked _: Void,
        parsing input: inout ParserSpan,
        endianness: Endianness,
        byteCount: Int
    ) throws(ParsingError) {
        unsafe try self.init(
            _unchecked: (),
            _parsing: &input,
            endianness: endianness,
            byteCount: byteCount
        )
    }

    @inlinable
    public init(
        parsing input: inout ParserSpan,
        endianness: Endianness,
        byteCount: Int
    ) throws(ParsingError) {
        try self.init(
            _parsing: &input,
            endianness: endianness,
            byteCount: byteCount
        )
    }

    @unsafe
    @inlinable
    public init<T: MultiByteInteger>(
        _unchecked _: Void,
        parsing input: inout ParserSpan,
        storedAsBigEndian storageType: T.Type
    ) throws(ParsingError) {
        let result = unsafe T(_unchecked: (), _parsingBigEndian: &input)
        self = try Self(_throwing: result)
    }

    @inlinable
    public init<T: MultiByteInteger>(
        parsing input: inout ParserSpan,
        storedAsBigEndian storageType: T.Type
    ) throws(ParsingError) {
        let result = try T(_parsingBigEndian: &input)
        self = try Self(_throwing: result)
    }

    @unsafe
    @inlinable
    public init<T: MultiByteInteger>(
        _unchecked _: Void,
        parsing input: inout ParserSpan,
        storedAsLittleEndian storageType: T.Type
    ) throws(ParsingError) {
        let result = unsafe T(_unchecked: (), _parsingLittleEndian: &input)
        self = try Self(_throwing: result)
    }

    @inlinable
    public init<T: MultiByteInteger>(
        parsing input: inout ParserSpan,
        storedAsLittleEndian storageType: T.Type
    ) throws(ParsingError) {
        let result = try T(_parsingLittleEndian: &input)
        self = try Self(_throwing: result)
    }

    @unsafe
    @inlinable
    public init<T: MultiByteInteger>(
        _unchecked _: Void,
        parsing input: inout ParserSpan,
        storedAs: T.Type,
        endianness: Endianness
    ) throws(ParsingError) {
        let result =
            unsafe endianness.isBigEndian
            ? T(_unchecked: (), _parsingBigEndian: &input)
            : T(_unchecked: (), _parsingLittleEndian: &input)
        self = try Self(_throwing: result)
    }

    @inlinable
    public init<T: MultiByteInteger>(
        parsing input: inout ParserSpan,
        storedAs storageType: T.Type,
        endianness: Endianness
    ) throws(ParsingError) {
        let result =
            try endianness.isBigEndian
            ? T(_parsingBigEndian: &input)
            : T(_parsingLittleEndian: &input)
        self = try Self(_throwing: result)
    }

    @unsafe
    @inlinable
    public init<T: SingleByteInteger>(
        _unchecked _: Void,
        parsing input: inout ParserSpan,
        storedAs: T.Type
    ) throws(ParsingError) {
        self = try unsafe Self(
            _throwing: T(truncatingIfNeeded: input.consumeUnchecked())
        )
    }

    @inlinable
    public init<T: SingleByteInteger>(
        parsing input: inout ParserSpan,
        storedAs storageType: T.Type
    ) throws(ParsingError) {
        guard let result = input.consume() else {
            throw ParsingError(
                status: .insufficientData,
                location: input.startPosition
            )
        }
        self = try Self(_throwing: T(truncatingIfNeeded: result))
    }

    @inlinable
    public init(parsingLEB128 input: inout ParserSpan) throws(ParsingError) {
        do {
            self = try input._reader.leb128(Self.self)
        } catch {
            let status = Self._consumeRefusedLEB128(&input)
            throw ParsingError(status: status, location: input.startPosition)
        }
    }

    @usableFromInline
    static func _consumeRefusedLEB128(
        _ input: inout ParserSpan
    ) -> ParsingError.Status {
        let limit = (Self.bitWidth + 6) / 7
        let availableBits = Self.bitWidth - 7 * (limit - 1)
        var taken = 0
        while let byte = input.consume() {
            taken += 1
            if byte & 0x80 == 0 || taken > limit { return .invalidValue }
            if taken == limit && availableBits < 7 {
                let mask: UInt8 = (1 &<< availableBits) &- 1
                let extra = byte & 0x7F & ~mask
                if extra != 0 && !(Self.isSigned && extra == ~mask & 0x7F) {
                    return .invalidValue
                }
            }
        }
        return .insufficientData
    }
}

extension RawRepresentable where RawValue: MultiByteInteger {
    @inlinable
    public init(parsingBigEndian input: inout ParserSpan) throws(ParsingError) {
        self = try Self(_rawValueThrowing: .init(parsingBigEndian: &input))
    }

    @inlinable
    public init(parsingLittleEndian input: inout ParserSpan) throws(ParsingError) {
        self = try Self(_rawValueThrowing: .init(parsingLittleEndian: &input))
    }

    @inlinable
    public init(
        parsing input: inout ParserSpan,
        endianness: Endianness
    )
        throws(ParsingError)
    {
        self = try Self(
            _rawValueThrowing:
                .init(parsing: &input, endianness: endianness)
        )
    }
}

extension RawRepresentable where RawValue: SingleByteInteger {
    @inlinable
    public init(parsing input: inout ParserSpan) throws(ParsingError) {
        guard let value = try Self(rawValue: .init(_parsingBigEndian: &input))
        else {
            throw ParsingError(
                status: .invalidValue,
                location: input.startPosition
            )
        }
        self = value
    }
}

extension RawRepresentable where RawValue: FixedWidthInteger & BitwiseCopyable {
    @inlinable
    public init(_rawValueThrowing rawValue: RawValue) throws(ParsingError) {
        guard let value = Self(rawValue: rawValue) else {
            throw ParsingError(
                status: .invalidValue,
                location: 0
            )
        }
        self = value
    }

    @inlinable
    public init<T: MultiByteInteger>(
        parsing input: inout ParserSpan,
        storedAsBigEndian storageType: T.Type
    ) throws(ParsingError) {
        self = try Self(
            _rawValueThrowing:
                .init(parsing: &input, storedAsBigEndian: T.self)
        )
    }

    @inlinable
    public init<T: MultiByteInteger>(
        parsing input: inout ParserSpan,
        storedAsLittleEndian storageType: T.Type
    ) throws(ParsingError) {
        self = try Self(
            _rawValueThrowing:
                .init(parsing: &input, storedAsLittleEndian: T.self)
        )
    }

    @inlinable
    public init<T: MultiByteInteger>(
        parsing input: inout ParserSpan,
        storedAs: T.Type,
        endianness: Endianness
    ) throws(ParsingError) {
        self = try Self(
            _rawValueThrowing:
                .init(parsing: &input, storedAs: T.self, endianness: endianness)
        )
    }

    @inlinable
    public init<T: SingleByteInteger>(
        parsing input: inout ParserSpan,
        storedAs: T.Type
    ) throws(ParsingError) {
        self = try Self(
            _rawValueThrowing:
                .init(parsing: &input, storedAs: T.self)
        )
    }
}
