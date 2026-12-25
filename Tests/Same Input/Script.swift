/// Bytes, and a list of reads to make from them.
struct Script {
    struct Step {
        var kind: Int
        var type: Int
        var argument: Int
        var big: Bool
    }

    var bytes: [UInt8]
    var steps: [Step]

    init(_ random: inout Random) {
        var bytes: [UInt8] = []
        let pieces = random.number(0...8)
        for _ in 0..<pieces {
            switch random.number(0...6) {
            case 0:
                bytes += repeatElement(UInt8(0), count: random.number(1...9))
            case 1:
                bytes += repeatElement(UInt8(0xFF), count: random.number(1...9))
            case 2:
                // A LEB128 number: continued bytes and a last one, with the edges of each width.
                let continued = random.pick([0, 1, 2, 3, 4, 5, 8, 9, 10, 17, 18, 19, 20])
                for _ in 0..<continued { bytes.append(random.pick([0x80, 0xFF, UInt8(0x80 | random.number(0...127))])) }
                bytes.append(random.pick([0x00, 0x01, 0x02, 0x03, 0x07, 0x0F, 0x3F, 0x40, 0x41, 0x7E, 0x7F, UInt8(random.number(0...127))]))
            case 3:
                // Text with a terminator, in UTF-8, some of it not valid.
                for _ in 0..<random.number(0...5) { bytes += random.pick([[0x41], [0xC3, 0xA9], [0xE2, 0x82, 0xAC], [0xC3], [0x80], [0x20]] as [[UInt8]]) }
                if random.chance(70) { bytes.append(0) }
            case 4:
                bytes += [random.pick([0x00, 0x7F, 0x80, 0xFF]), UInt8(random.number(0...255))]
            default:
                for _ in 0..<random.number(1...8) { bytes.append(UInt8(random.number(0...255))) }
            }
        }
        self.bytes = bytes
        var steps: [Step] = []
        for _ in 0..<random.number(1...14) {
            steps.append(
                Step(
                    kind: random.number(0...99),
                    type: random.number(0...9),
                    argument: random.chance(5)
                        ? random.pick([Int.min, Int.max, Int.max / 2 + 1, -2])
                        : random.pick([-1, 0, 1, 1, 2, 2, 3, 3, 4, 4, 5, 6, 7, 8, 9, 10, 15, 16, 17, 20, bytes.count, bytes.count + 1]),
                    big: random.chance(50)))
        }
        self.steps = steps
    }

    var text: String {
        "bytes " + bytes.map { String($0, radix: 16) }.joined(separator: " ") + "; steps "
            + steps.map { "(\($0.kind) \($0.type) \($0.argument) \($0.big ? "big" : "little"))" }.joined(separator: " ")
    }
}
