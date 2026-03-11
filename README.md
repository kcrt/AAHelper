# AAHelper

A Swift framework that provides a high-level interface for working with Apple's [AppleArchive](https://developer.apple.com/documentation/applearchive) framework.

## Overview

AAHelper simplifies common compression and archiving tasks by wrapping the low-level stream-based AppleArchive APIs. It handles stream management internally and exposes straightforward methods for compressing data and working with multi-file archives.

**Requirements:** iOS 15+ / macOS 12 (Monterey)+

## Features

- Compress and decompress `Data` using any `ArchiveCompression` algorithm (defaults to LZFSE)
- Pack multiple named files into a single compressed archive
- Unpack one, several, or all files from a compressed archive
- List file names contained in an archive
- File system convenience methods for reading/writing archives directly to disk

## Installation

### Swift Package Manager

Add AAHelper to your `Package.swift`:

```swift
dependencies: [
    .package(url: "https://github.com/kcrt/AAHelper.git", from: "1.0.0"),
]
```

Or add it via Xcode: **File > Add Package Dependencies…** and enter the repository URL.

## Usage

```swift
import AAHelper

let helper = ArchiveHelper()

// Single data compression
let compressed = try helper.compress(data)
let original   = try helper.decompress(compressed)

// Multi-file archive
let archive = try helper.packMultiple(["file1.txt": data1, "file2.txt": data2])
let names   = try helper.listUpInMultiple(archive)          // ["file1.txt", "file2.txt"]
let file1   = try helper.unpackFromMultiple(archive, entryName: "file1.txt")
let all     = try helper.unpackAllFromMultiple(archive)     // [String: Data]
```

## Building

Run the build script to produce an XCFramework for iOS and macOS:

```sh
./build.sh
```

## Testing

```sh
xcodebuild -scheme AAHelper test
```
