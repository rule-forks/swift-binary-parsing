# swift-binary-parsing

Building this package gives a work under the AGPL 3.0 (`LICENSE`) or under rule.codes' commercial licence, sold at https://rule.codes.

A fork of `apple/swift-binary-parsing`. Not affiliated with `apple`.

The API of [swift-binary-parsing](https://github.com/apple/swift-binary-parsing) 0.0.4, over rule.codes.

Code that is written against swift-binary-parsing builds against this package when its manifest changes the lines below. The module is still `BinaryParsing`, and swift-binary-parsing's own tests pass against it.

| swift-binary-parsing's name | What gives it here |
|---|---|
| `ParserSpan`: reading, dividing and seeking within borrowed bytes | `Binary.Reader` of [binary](https://github.com/rule-codes/binary) |
| The integer initializers, of any width and byte order, and LEB128 | `Binary.Reader`; this package keeps the original's padding rules and error positions |
| `ParsingError`, `ParserRange`, `Endianness`, the string, array and range initializers, the optional operators and `#magicNumber` | swift-binary-parsing's code |

```swift
// swift-binary-parsing's package
.package(url: "https://github.com/apple/swift-binary-parsing", from: "0.0.4")
.product(name: "BinaryParsing", package: "swift-binary-parsing")

// This fork
.package(url: "https://github.com/rule-forks/swift-binary-parsing", branch: "main")
.product(name: "BinaryParsing", package: "swift-binary-parsing")
```

On Apple platforms the manifest also declares at least version 27 for each platform it builds for, because this package does:

```swift
platforms: [.macOS("27.0"), .iOS("27.0")]
```

SwiftPM names a package by the last part of its URL, and the fork's is the original's, so each `package:` name stays as it is.

Where another dependency still takes the original, the root package also sets a mirror, with the original's URL exactly as that dependency writes it, `.git` included:

```sh
swift package config set-mirror --original https://github.com/apple/swift-binary-parsing --mirror https://github.com/rule-forks/swift-binary-parsing
```

On Apple platforms a mirror helps only where the package that takes the original declares version 27 too: SwiftPM refuses a package that depends on one with a higher minimum version than its own. Most libraries declare a lower one, and such a library needs a fork of its own before it can stand beside this one there. Linux has no such limit.

Name the branch `main`: there are no version tags until rule.codes' packages have theirs. It builds with Swift 6.4 for Linux and for macOS, iOS, tvOS, watchOS and visionOS 27. The original's sources are here in rule.codes' format and without their comments. Its Embedded target is kept in the manifest and has not been built here. The original's `parser-test` executable, which is no product of it, is not here. No rule.codes package depends on this one.

`Tests/Same Input` gives this package and the original the same bytes and reads, made from a seed, and `rule codes fork input` compares what comes out.

## License

This package's own code is under AGPL 3.0 only, in `LICENSE`. rule.codes sells a commercial licence for it at https://rule.codes. The code, names, tests and examples of swift-binary-parsing are Apple Inc.'s and the Swift project authors', under the Apache License 2.0 with Runtime Library Exception in `LICENSE-APACHE`. Each file that comes from it keeps its notice, and each one changed here says so.
