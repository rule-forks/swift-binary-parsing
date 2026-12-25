import BinaryParsing
import Foundation

enum Byte8: UInt8 { case zero = 0, one = 1, two = 2, high = 0xFF }
enum Word16: UInt16 { case zero = 0, one = 1, high = 0xFFFF }

/// Each read is followed by where the span then stands, after a failure too.
enum Reading {
    typealias Read = (Script.Step, inout ParserSpan, inout [ParserRange]) throws -> String

    static func run(_ script: Script, _ read: Read) -> String {
        script.bytes.withUnsafeBytes { buffer in
            var input = ParserSpan(_unsafeBytes: buffer)
            return script.steps.reduce(into: (lines: [String](), ranges: [ParserRange]())) { state, step in
                let found: String
                do {
                    found = try read(step, &input, &state.ranges)
                } catch {
                    found = described(error)
                }
                state.lines.append("\(found) [\(input.startPosition)..<\(input.endPosition) \(input.count) \(input.isEmpty)]")
            }.lines.joined(separator: "; ")
        }
    }

    static func described(_ error: any Error) -> String {
        guard let error = error as? ParsingError else { return "error \(error)" }
        return "\(error.status) at \(error.location.map(String.init) ?? "-")"
    }

    static func integer(_ step: Script.Step, _ input: inout ParserSpan, _: inout [ParserRange]) throws -> String {
        switch step.type {
        case 0: return try multiByte(UInt16.self, step, &input)
        case 1: return try multiByte(Int16.self, step, &input)
        case 2: return try multiByte(UInt32.self, step, &input)
        case 3: return try multiByte(Int32.self, step, &input)
        case 4: return try multiByte(UInt64.self, step, &input)
        case 5: return try multiByte(Int64.self, step, &input)
        case 6: return try sized(Int.self, step, &input)
        case 7: return try sized(UInt.self, step, &input)
        case 8: return try singleByte(UInt8.self, step, &input)
        default: return try singleByte(Int8.self, step, &input)
        }
    }

    static func sized<T: FixedWidthInteger & BitwiseCopyable>(
        _: T.Type, _ step: Script.Step, _ input: inout ParserSpan
    ) throws -> String {
        let endianness: Endianness = step.big ? .big : .little
        switch step.kind % 6 {
        case 0: return "\(try T(parsingBigEndian: &input, byteCount: step.argument))"
        case 1: return "\(try T(parsingLittleEndian: &input, byteCount: step.argument))"
        case 2: return "\(try T(parsing: &input, endianness: endianness, byteCount: step.argument))"
        case 3: return "\(try T(parsing: &input, storedAsBigEndian: UInt32.self))"
        case 4: return "\(try T(parsing: &input, storedAsLittleEndian: Int64.self))"
        default: return "\(try T(parsing: &input, storedAs: Int8.self))"
        }
    }

    static func multiByte<T: MultiByteInteger & BitwiseCopyable>(
        _ type: T.Type, _ step: Script.Step, _ input: inout ParserSpan
    ) throws -> String {
        let endianness: Endianness = step.big ? .big : .little
        switch step.kind % 9 {
        case 0: return "\(try T(parsingBigEndian: &input))"
        case 1: return "\(try T(parsingLittleEndian: &input))"
        case 2: return "\(try T(parsing: &input, endianness: endianness))"
        case 3: return "\(try T(parsing: &input, storedAs: UInt16.self, endianness: endianness))"
        case 4: return "\(try T(parsing: &input, storedAs: UInt8.self))"
        default: return try sized(type, step, &input)
        }
    }

    static func singleByte<T: SingleByteInteger & FixedWidthInteger & BitwiseCopyable>(
        _ type: T.Type, _ step: Script.Step, _ input: inout ParserSpan
    ) throws -> String {
        switch step.kind % 9 {
        case 0: return "\(try T(parsing: &input))"
        case 1: return "\(try Byte8(parsing: &input))"
        case 2: return "\(try Word16(parsingBigEndian: &input))"
        case 3: return "\(try Word16(parsing: &input, storedAs: UInt8.self))"
        default: return try sized(type, step, &input)
        }
    }

    static func leb128(_ step: Script.Step, _ input: inout ParserSpan, _: inout [ParserRange]) throws -> String {
        switch step.type {
        case 0: return "\(try UInt8(parsingLEB128: &input))"
        case 1: return "\(try Int8(parsingLEB128: &input))"
        case 2: return "\(try UInt16(parsingLEB128: &input))"
        case 3: return "\(try Int16(parsingLEB128: &input))"
        case 4: return "\(try UInt32(parsingLEB128: &input))"
        case 5: return "\(try Int32(parsingLEB128: &input))"
        case 6: return "\(try UInt64(parsingLEB128: &input))"
        case 7: return "\(try Int64(parsingLEB128: &input))"
        case 8: return "\(try Int(parsingLEB128: &input))"
        default: return "\(try UInt(parsingLEB128: &input))"
        }
    }

    static func collection(_ step: Script.Step, _ input: inout ParserSpan, _: inout [ParserRange]) throws -> String {
        let n = step.argument
        switch step.kind % 13 {
        case 0: return "\([UInt8](parsingRemainingBytes: &input))"
        case 1: return "\(try [UInt8](parsing: &input, byteCount: n))"
        case 2: return "\(try Data(parsing: &input, byteCount: n) as NSData)"
        case 3:
            let four = try InlineArray<4, UInt8>(parsing: &input)
            return "\(four[0]) \(four[1]) \(four[2]) \(four[3])"
        case 4: return try String(parsingNulTerminated: &input).debugDescription
        case 5: return String(parsingUTF8: &input).debugDescription
        case 6: return try String(parsingUTF8: &input, count: n).debugDescription
        case 7: return try String(parsingUTF16: &input).debugDescription
        case 8: return try String(parsingUTF16: &input, codeUnitCount: n).debugDescription
        case 9: return "\(try [UInt16](parsing: &input, count: n) { try UInt16(parsingBigEndian: &$0) })"
        case 10: return "\(try [Int8](parsingAll: &input) { try Int8(parsing: &$0) })"
        case 11:
            let pairs = try InlineArray<3, UInt16>(parsing: &input) { try UInt16(parsingLittleEndian: &$0) }
            return "\(pairs[0]) \(pairs[1]) \(pairs[2])"
        default: return "\(Data(parsingRemainingBytes: &input) as NSData)"
        }
    }

    static func movement(_ step: Script.Step, _ input: inout ParserSpan, _ ranges: inout [ParserRange]) throws -> String {
        let n = step.argument
        let range = ranges.isEmpty ? input.parserRange : ranges[step.type % ranges.count]
        switch step.kind % 20 {
        case 0:
            var slice = try input.sliceSpan(byteCount: n)
            return "slice \(rest(&slice))"
        case 1:
            var slice = try input.sliceSpan(objectStride: step.type - 1, objectCount: n)
            return "slice \(rest(&slice))"
        case 2:
            ranges.append(try input.sliceRange(byteCount: n))
            return "range \(ranges[ranges.count - 1])"
        case 3:
            ranges.append(try input.sliceRange(objectStride: step.type - 1, objectCount: n))
            return "range \(ranges[ranges.count - 1])"
        case 4:
            ranges.append(input.sliceRemainingRange())
            return "range \(ranges[ranges.count - 1])"
        case 5:
            try input.seek(toRange: range)
            return "at range"
        case 6:
            try input.seek(toRelativeOffset: n)
            return "relative"
        case 7:
            try input.seek(toAbsoluteOffset: n)
            return "absolute"
        case 8:
            try input.seek(toOffsetFromEnd: n)
            return "from end"
        case 9:
            var other = try input.seeking(toRange: range)
            return "seeking \(rest(&other))"
        case 10:
            var other = try input.seeking(toRelativeOffset: n)
            return "seeking \(rest(&other))"
        case 11:
            var other = try input.seeking(toAbsoluteOffset: n)
            return "seeking \(rest(&other))"
        case 12:
            var other = try input.seeking(toOffsetFromEnd: n)
            return "seeking \(rest(&other))"
        case 13:
            var piece = try input.extract(byteCount: n)
            return "extract \(piece.startPosition)..<\(piece.endPosition) \(rest(&piece))"
        case 14:
            var piece = input.extractRemaining()
            return "extract \(piece.startPosition)..<\(piece.endPosition) \(rest(&piece))"
        case 15:
            return try input.atomically { span in
                let first = try UInt16(parsingBigEndian: &span)
                let second = try UInt8(parsing: &span, storedAs: UInt8.self)
                return "atomically \(first) \(second)"
            }
        case 16:
            let found = try Range(parsingStartAndCount: &input) { try Int8(parsing: &$0) }
            return "start and count \(found)"
        case 17:
            let found = try ClosedRange(parsingStartAndEnd: &input) { try UInt8(parsing: &$0) }
            return "start and end \(found)"
        case 18:
            let span = try input.sliceUTF8Span(byteCount: n)
            return "UTF-8 of \(span.count)"
        default:
            var piece = try input.extract(objectStride: step.type - 1, objectCount: n)
            return "extract \(rest(&piece))"
        }
    }

    static func rest(_ span: inout ParserSpan) -> String {
        let start = span.startPosition
        let bytes = [UInt8](parsingRemainingBytes: &span)
        return "from \(start): \(bytes)"
    }

    /// The same reads through the adapters for an array and a slice of one.
    static func provided(_ script: Script) -> String {
        let read: (inout ParserSpan) -> String = { input in
            var found: [String] = []
            for step in script.steps {
                do {
                    var none: [ParserRange] = []
                    found.append(try integer(step, &input, &none))
                } catch {
                    found.append(described(error))
                }
            }
            return found.joined(separator: " ")
        }
        var range = ParserSpan.fullRange(of: script.bytes)
        let whole = script.bytes.withParserSpan { read(&$0) }
        let slice = script.bytes[min(1, script.bytes.count)...].withParserSpan { read(&$0) }
        let ranged: String
        do {
            ranged = try script.bytes.withParserSpan(usingRange: &range) { (span: inout ParserSpan) throws(ParsingError) in
                _ = try? UInt8(parsing: &span)
                return "\(span.startPosition)"
            }
        } catch {
            ranged = described(error)
        }
        let data = Data(script.bytes).withParserSpan { read(&$0) }
        return [whole, slice, ranged, "\(range)", data].joined(separator: " | ")
    }
}

extension ParserSpan {
    static func fullRange(of bytes: [UInt8]) -> ParserRange {
        bytes.withParserSpan { $0.parserRange }
    }
}
