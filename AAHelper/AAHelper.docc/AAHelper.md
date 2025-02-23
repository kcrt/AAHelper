# ``AAHelper``

A Swift framework that simplifies working with AppleArchive

## Overview

AppleArchiveHelper provides a high-level interface for compressing, decompressing, and managing archive files using Apple's native compression algorithms. The framework makes it easy to work with both single files and multi-file archives while handling all the complexities of stream management and data processing.

Key features include:
- Single data compression and decompression
- Multiple data archive creation and extraction
- Support for various compression algorithms (LZFSE by default)

This framework is built on top of AppleArchive framework, which is available in macOS 10.14 / iOS 14.0 / iPadOS 14.0 and later. Please see [the official documentation](https://developer.apple.com/documentation/applearchive) for more information on the underlying APIs.
  - This framework targets: iOS 15, macOS 10.14 (Sonoma), and visionOS 2.0

## Topics

### Essentials

- ``ArchiveHelper``
