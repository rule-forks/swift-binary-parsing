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
public import Byte
public import Cardinal
public import Ordinal

public struct ParserSpan: ~Escapable, ~Copyable {
    @usableFromInline
    var _reader: Binary.Reader<Swift.Span<Byte>>

    @inlinable
    @_lifetime(copy bytes)
    public init(_ bytes: RawSpan) {
        self._reader = Binary.Reader(
            storage: unsafe Swift.Span<Byte>(_bytes: bytes)
        )
    }

    @inlinable
    @_lifetime(copy other)
    init(copying other: borrowing ParserSpan) {
        self._reader = Self._window(
            other._reader.storage,
            other._lowerBound,
            other._upperBound
        )
    }

    @unsafe
    @inlinable
    @_lifetime(borrow buffer)
    public init(_unsafeBytes buffer: UnsafeRawBufferPointer) {
        let bytes = unsafe RawSpan(_unsafeBytes: buffer)
        self._reader = Binary.Reader(
            storage: unsafe Swift.Span<Byte>(_bytes: bytes)
        )
    }
}

extension ParserSpan: Sendable {}

extension ParserSpan {
    public var startPosition: Int { _lowerBound }

    public var endPosition: Int { _upperBound }

    var description: String {
        let lowerBoundToShow = (_lowerBound / 16) * 16
        let upperBoundToShow = max(_lowerBound + 64, _bytes.byteCount)
        return "ParserSpan[\(lowerBoundToShow)-\(upperBoundToShow)]"
    }
}

extension ParserSpan {
    @inlinable
    @_lifetime(copy self)
    mutating func divide(at index: Int) -> ParserSpan {
        precondition(index >= _lowerBound)
        precondition(index <= _upperBound)
        do {
            let piece = try _reader.split(Cardinal(UInt(index &- _lowerBound)))
            return ParserSpan(_piece: piece)
        } catch {
            preconditionFailure("a division is within the span")
        }
    }

    @inlinable
    @_lifetime(copy piece)
    init(_piece piece: consuming Binary.Reader<Swift.Span<Byte>>) {
        self._reader = piece
    }

    @inlinable
    @_lifetime(copy self)
    mutating func divide(atOffset offset: Int) -> ParserSpan {
        divide(at: startPosition &+ offset)
    }

    @usableFromInline
    subscript(offset i: Int) -> UInt8 {
        precondition(i >= 0)
        precondition(i < count)
        return _reader.storage[_lowerBound &+ i].bitPattern
    }

    @usableFromInline
    @_lifetime(copy self)
    consuming func extracted() -> ParserSpan {
        Self(bytes)
    }
}

extension ParserSpan {
    @_alwaysEmitIntoClient
    @inlinable
    @unsafe
    public func withUnsafeBytes<T, E>(
        _ body: (UnsafeRawBufferPointer) throws(E) -> T
    ) throws(E) -> T {
        try _bytes.withUnsafeBytes { fullBuffer throws(E) in
            let buffer = unsafe UnsafeRawBufferPointer(
                rebasing: fullBuffer[_lowerBound..<_upperBound]
            )
            return try unsafe body(buffer)
        }
    }
}

extension ParserSpan {
    @_lifetime(copy self)
    @usableFromInline
    internal mutating func _divide(
        atByteOffset count: some FixedWidthInteger
    ) throws(ParsingError) -> ParserSpan {
        guard let count = Int(exactly: count), count >= 0 else {
            throw ParsingError(status: .invalidValue, location: startPosition)
        }
        guard self.count >= count else {
            throw ParsingError(status: .insufficientData, location: startPosition)
        }
        return divide(atOffset: count)
    }
}

extension ParserSpan {
    @inlinable
    @discardableResult
    mutating func consume() -> UInt8? {
        do {
            return try _reader.byte().bitPattern
        } catch {
            return nil
        }
    }

    @unsafe
    @inlinable
    #if compiler(<6.3)
        @_lifetime(copy self)
    #endif
    mutating func consumeUnchecked(type: UInt8.Type = UInt8.self) -> UInt8 {
        guard let byte = consume() else {
            preconditionFailure("a byte is left to consume")
        }
        return byte
    }

    @unsafe
    @inlinable
    #if compiler(<6.3)
        @_lifetime(copy self)
    #endif
    mutating func consumeUnchecked<T: FixedWidthInteger & BitwiseCopyable>(
        type: T.Type
    ) -> T {
        #if _endian(little)
            return unsafe _load(T.self, byteCount: T.bitWidth / 8, endianness: .little)
        #else
            return unsafe _load(T.self, byteCount: T.bitWidth / 8, endianness: .big)
        #endif
    }

    @unsafe
    @inlinable
    #if compiler(<6.3)
        @_lifetime(copy self)
    #endif
    mutating func _load<T: FixedWidthInteger>(
        _: T.Type,
        byteCount: Int,
        endianness: Binary.Endianness
    ) -> T {
        do {
            return try _reader.integer(
                T.self,
                byteCount: Cardinal(UInt(byteCount)),
                endianness: endianness
            )
        } catch {
            preconditionFailure("the bytes of an integer are within the span")
        }
    }
}

extension ParserSpan {
    @inlinable
    #if compiler(<6.3)
        @_lifetime(&self)
    #endif
    public mutating func atomically<T, E>(
        _ body: (inout ParserSpan) throws(E) -> T
    ) throws(E) -> T {
        var copy = ParserSpan(copying: self)
        let result = try body(&copy)
        self = copy
        return result
    }
}

extension ParserSpan {

    @inlinable
    @_lifetime(copy storage)
    static func _window(
        _ storage: Swift.Span<Byte>,
        _ lower: Int,
        _ upper: Int
    ) -> Binary.Reader<Swift.Span<Byte>> {
        do {
            return try Binary.Reader(
                storage: storage,
                start: Ordinal(UInt(lower)),
                end: Ordinal(UInt(upper))
            )
        } catch {
            preconditionFailure("a parser span is within its memory")
        }
    }

    @usableFromInline
    var _bytes: RawSpan {
        @inlinable
        @_lifetime(copy self)
        borrowing get {
            unsafe _reader.storage.bytes
        }
    }

    @inlinable
    var _lowerBound: Int {
        Int(bitPattern: _reader.index)
    }

    @inlinable
    var _upperBound: Int {
        Int(bitPattern: _reader.end)
    }

    @inlinable
    #if compiler(<6.3)
        @_lifetime(&self)
    #endif
    mutating func _bound(_ lower: Int, _ upper: Int) {
        _reader = Self._window(_reader.storage, lower, upper)
    }

    @inlinable
    public var count: Int {
        _upperBound &- _lowerBound
    }

    @inlinable
    public var isEmpty: Bool {
        _lowerBound == _upperBound
    }

    public var bytes: RawSpan {
        @inlinable
        @_lifetime(copy self)
        borrowing get {
            unsafe _bytes.extracting(
                unchecked: Range(uncheckedBounds: (_lowerBound, _upperBound))
            )
        }
    }
}
