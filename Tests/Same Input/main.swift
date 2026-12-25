import BinaryParsing

Same(
    make: Script.init,
    show: \.text,
    causes: [],
    operations: [
        ("integers", { Reading.run($0, Reading.integer) }),
        ("LEB128", { Reading.run($0, Reading.leb128) }),
        ("arrays and strings", { Reading.run($0, Reading.collection) }),
        ("slices, seeks and ranges", { Reading.run($0, Reading.movement) }),
        ("from an array", { Reading.provided($0) }),
    ]
).run()
