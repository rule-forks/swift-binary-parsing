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

public protocol SingleByteInteger: FixedWidthInteger, BitwiseCopyable {}

extension UInt8: SingleByteInteger {}
extension Int8: SingleByteInteger {}

extension UInt16: MultiByteInteger {}
extension Int16: MultiByteInteger {}
extension UInt32: MultiByteInteger {}
extension Int32: MultiByteInteger {}
extension UInt64: MultiByteInteger {}
extension Int64: MultiByteInteger {}

extension UInt: PlatformWidthInteger {}
extension Int: PlatformWidthInteger {}
