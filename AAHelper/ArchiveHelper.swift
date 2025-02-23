//
//  AAHelper.swift
//  AAHelper
//
//  Created by TAKAHASHI, Kyohei (kcrt) on 2025/02/23.
//

import Foundation
import AppleArchive

/// A helper class that provides high-level operations for working with Apple Archive compression and archiving.
/// This class simplifies common tasks like compressing/decompressing single files and working with multi-file archives.
public class ArchiveHelper: NSObject {
    // MARK: - Constants
    private enum Constants {
        static let bufferSize = 32768 // 32kB
    }
    
    // MARK: - Error Types
    public enum ArchiveHelperError: Error {
        case streamCreationFailed
        case fileNotFound
        case invalidData
    }
    
    // MARK: - Private Helper Methods
    /// Creates a temporary file stream for intermediate storage during compression/decompression operations.
    /// - Returns: A new `ArchiveByteStream` instance configured for temporary file storage.
    /// - Throws: `ArchiveHelperError.streamCreationFailed` if the stream creation fails.
    private func createTemporaryStream() throws -> ArchiveByteStream {
        guard let stream = ArchiveByteStream.temporaryFileStream() else {
            throw ArchiveHelperError.streamCreationFailed
        }
        return stream
    }
    
    /// Reads all data from the given archive byte stream into a Data object.
    /// - Parameter stream: The stream to read from.
    /// - Returns: The data read from the stream.
    /// - Throws: Any errors that occur during the read operation.
    private func readDataFromStream(_ stream: ArchiveByteStream) throws -> Data {
        var data = Data()
        let buffer = UnsafeMutableBufferPointer<UInt8>.allocate(capacity: Constants.bufferSize)
        defer { buffer.deallocate() }
        
        while true {
            let bytesRead = try stream.read(into: UnsafeMutableRawBufferPointer(buffer))
            if bytesRead == 0 { break }
            data.append(buffer.baseAddress!, count: bytesRead)
        }
        
        return data
    }
    
    /// Writes data to the specified archive byte stream.
    /// - Parameters:
    ///   - data: The data to write.
    ///   - stream: The stream to write to.
    /// - Throws: Any errors that occur during the write operation.
    private func writeData(_ data: Data, to stream: ArchiveByteStream) throws {
        try data.withUnsafeBytes { buffer in
            _ = try stream.write(from: buffer)
        }
    }
    
    /// Processes blob data from a decode stream, either reading or skipping the data.
    /// - Parameters:
    ///   - decodeStream: The stream to process data from.
    ///   - key: The field key identifying the blob data.
    ///   - size: The size of the blob data in bytes.
    ///   - skip: If true, skips the data instead of reading it.
    /// - Returns: The processed data if skip is false, empty Data otherwise.
    /// - Throws: Any errors that occur during processing.
    private func processBlobData(in decodeStream: ArchiveStream, key: ArchiveHeader.FieldKey, size: Int, skip: Bool = false) throws -> Data {
        var fileData = skip ? Data() : Data(capacity: size)
        let buffer = UnsafeMutableBufferPointer<UInt8>.allocate(capacity: Constants.bufferSize)
        defer { buffer.deallocate() }
        
        var remaining = size
        while remaining > 0 {
            let toRead = min(remaining, buffer.count)
            let rawBuffer = UnsafeMutableRawBufferPointer(buffer)
            try decodeStream.readBlob(key: key, into: UnsafeMutableRawBufferPointer(rebasing: rawBuffer.prefix(toRead)))
            if !skip {
                fileData.append(buffer.baseAddress!, count: toRead)
            }
            remaining -= toRead
        }
        
        return fileData
    }
    
    /// Skips blob data in a decode stream without reading it into memory.
    /// - Parameters:
    ///   - decodeStream: The stream containing the blob data.
    ///   - key: The field key identifying the blob data.
    ///   - size: The size of the blob data to skip in bytes.
    /// - Throws: Any errors that occur during the skip operation.
    private func skipBlobData(in decodeStream: ArchiveStream, key: ArchiveHeader.FieldKey, size: Int) throws {
        _ = try processBlobData(in: decodeStream, key: key, size: size, skip: true)
    }
    
    /// Reads blob data from a decode stream into memory.
    /// - Parameters:
    ///   - decodeStream: The stream to read from.
    ///   - key: The field key identifying the blob data.
    ///   - size: The size of the blob data in bytes.
    /// - Returns: The read blob data.
    /// - Throws: Any errors that occur during the read operation.
    private func readBlobData(from decodeStream: ArchiveStream, key: ArchiveHeader.FieldKey, size: Int) throws -> Data {
        return try processBlobData(in: decodeStream, key: key, size: size)
    }
    
    public override init() {
        super.init()
    }
    // MARK: - Private Stream Creation Methods
    /// Creates a compression stream that writes to the specified output stream.
    /// - Parameters:
    ///   - stream: The output stream to write compressed data to.
    ///   - compression: The compression algorithm to use.
    /// - Returns: A new compression stream.
    /// - Throws: `ArchiveHelperError.streamCreationFailed` if the stream creation fails.
    private func createCompressionStream(writingTo stream: ArchiveByteStream, using compression: ArchiveCompression) throws -> ArchiveByteStream {
        guard let compressionStream = ArchiveByteStream.compressionStream(
            using: compression,
            writingTo: stream
        ) else {
            throw ArchiveHelperError.streamCreationFailed
        }
        return compressionStream
    }
    
    /// Creates a decompression stream that reads from the specified input stream.
    /// - Parameter stream: The input stream containing compressed data.
    /// - Returns: A new decompression stream.
    /// - Throws: `ArchiveHelperError.streamCreationFailed` if the stream creation fails.
    private func createDecompressionStream(readingFrom stream: ArchiveByteStream) throws -> ArchiveByteStream {
        guard let decompressionStream = ArchiveByteStream.decompressionStream(readingFrom: stream) else {
            throw ArchiveHelperError.streamCreationFailed
        }
        return decompressionStream
    }
    
    /// Creates an encode stream for writing archive entries.
    /// - Parameter stream: The output stream to write encoded data to.
    /// - Returns: A new encode stream.
    /// - Throws: `ArchiveHelperError.streamCreationFailed` if the stream creation fails.
    private func createEncodeStream(writingTo stream: ArchiveByteStream) throws -> ArchiveStream {
        guard let encodeStream = ArchiveStream.encodeStream(writingTo: stream) else {
            throw ArchiveHelperError.streamCreationFailed
        }
        return encodeStream
    }
    
    /// Creates a decode stream for reading archive entries.
    /// - Parameter stream: The input stream containing encoded data.
    /// - Returns: A new decode stream.
    /// - Throws: `ArchiveHelperError.streamCreationFailed` if the stream creation fails.
    private func createDecodeStream(readingFrom stream: ArchiveByteStream) throws -> ArchiveStream {
        guard let decodeStream = ArchiveStream.decodeStream(readingFrom: stream) else {
            throw ArchiveHelperError.streamCreationFailed
        }
        return decodeStream
    }
    
    // MARK: - Single File Compression
    /// Compresses the provided data using the specified compression algorithm.
    /// - Parameters:
    ///   - data: The data to compress.
    ///   - archiveCompression: The compression algorithm to use (defaults to .lzfse).
    /// - Returns: The compressed data.
    /// - Throws: Any errors that occur during compression.
    public func compress(_ data: Data, using archiveCompression: ArchiveCompression = .lzfse) throws -> Data {
        let tempStream = try createTemporaryStream()
        defer { try? tempStream.close() }
        
        let compressionStream = try createCompressionStream(writingTo: tempStream, using: archiveCompression)
        defer { try? compressionStream.close() }
        
        try writeData(data, to: compressionStream)
        try compressionStream.close()
        
        _ = try tempStream.seek(toOffset: 0, relativeTo: .start)
        return try readDataFromStream(tempStream)
    }
    
    /// Decompresses the provided compressed data.
    /// - Parameter data: The compressed data to decompress.
    /// - Returns: The decompressed data.
    /// - Throws: Any errors that occur during decompression.
    public func decompress(_ data: Data) throws -> Data {
        let tempStream = try createTemporaryStream()
        defer { try? tempStream.close() }
        
        try writeData(data, to: tempStream)
        _ = try tempStream.seek(toOffset: 0, relativeTo: .start)
        
        let decompressionStream = try createDecompressionStream(readingFrom: tempStream)
        defer { try? decompressionStream.close() }
        
        return try readDataFromStream(decompressionStream)
    }
    // MARK: - Multiple File Operations
    /// Packs multiple files into a single compressed archive.
    /// - Parameters:
    ///   - entries: A dictionary mapping file names to their data.
    ///   - archiveCompression: The compression algorithm to use (defaults to .lzfse).
    /// - Returns: The compressed archive data containing all entries.
    /// - Throws: Any errors that occur during packing or compression.
    public func packMultiple(_ entries: [String: Data], using archiveCompression: ArchiveCompression = .lzfse) throws -> Data {
        let tempStream = try createTemporaryStream()
        defer { try? tempStream.close() }
        
        let compressionStream = try createCompressionStream(writingTo: tempStream, using: archiveCompression)
        defer { try? compressionStream.close() }
        
        let encodeStream = try createEncodeStream(writingTo: compressionStream)
        defer { try? encodeStream.close() }
        
        // Write entries
        for (entryName, data) in entries {
            let header = ArchiveHeader()
            header.append(.string(key: ArchiveHeader.FieldKey("PAT"), value: entryName))
            header.append(.uint(key: ArchiveHeader.FieldKey("TYP"), value: UInt64(ArchiveHeader.EntryType.regularFile.rawValue)))
            header.append(.uint(key: ArchiveHeader.FieldKey("SIZ"), value: UInt64(data.count)))
            header.append(.blob(key: ArchiveHeader.FieldKey("DAT"), size: UInt64(data.count)))
            
            try encodeStream.writeHeader(header)
            try data.withUnsafeBytes { buffer in
                try encodeStream.writeBlob(key: ArchiveHeader.FieldKey("DAT"), from: buffer)
            }
        }
        
        try encodeStream.close()
        try compressionStream.close()
        
        _ = try tempStream.seek(toOffset: 0, relativeTo: .start)
        return try readDataFromStream(tempStream)
    }
    
    /// Extracts specified files from a compressed archive.
    /// - Parameters:
    ///   - archiveData: The compressed archive data.
    ///   - entryNames: Array of file names to extract. If empty, extracts all files.
    /// - Returns: A dictionary mapping file names to their extracted data.
    /// - Throws: `ArchiveHelperError.fileNotFound` if specified files are not found.
    public func unpackFromMultiple(_ archiveData: Data, entryNames: [String]) throws -> [String: Data] {
        let tempStream = try createTemporaryStream()
        defer { try? tempStream.close() }
        
        try writeData(archiveData, to: tempStream)
        _ = try tempStream.seek(toOffset: 0, relativeTo: .start)
        
        let decompressionStream = try createDecompressionStream(readingFrom: tempStream)
        defer { try? decompressionStream.close() }
        
        let decodeStream = try createDecodeStream(readingFrom: decompressionStream)
        defer { try? decodeStream.close() }
        
        var files = [String: Data]()
        while let header = try decodeStream.readHeader() {
            if let path = header.entryPath {
                let shouldExtract = entryNames.isEmpty || entryNames.contains(path.string)
                if shouldExtract {
                    var fileData = Data()
                    for field in header {
                        if case .blob(let key, let size, _) = field {
                            fileData = try readBlobData(from: decodeStream, key: key, size: Int(size))
                        }
                    }
                    files[path.string] = fileData
                } else {
                    // Skip files not in entryNames
                    for field in header {
                        if case .blob(let key, let size, _) = field {
                            try skipBlobData(in: decodeStream, key: key, size: Int(size))
                        }
                    }
                }
            } else {
                // Skip files without valid paths
                for field in header {
                    if case .blob(let key, let size, _) = field {
                        try skipBlobData(in: decodeStream, key: key, size: Int(size))
                    }
                }
            }
        }
        
        // If specific entries were requested but none were found, throw an error
        if !entryNames.isEmpty && files.isEmpty {
            throw ArchiveHelperError.fileNotFound
        }
        
        return files
    }
    
    /// Extracts a single file from a compressed archive.
    /// - Parameters:
    ///   - archiveData: The compressed archive data.
    ///   - entryName: The name of the file to extract.
    /// - Returns: The extracted file data.
    /// - Throws: `ArchiveHelperError.fileNotFound` if the specified file is not found.
    public func unpackFromMultiple(_ archiveData: Data, entryName: String) throws -> Data {
        let result = try unpackFromMultiple(archiveData, entryNames: [entryName])
        guard let fileData = result[entryName] else {
            throw ArchiveHelperError.fileNotFound
        }
        return fileData
    }
    
    /// Lists all file names contained in a compressed archive.
    /// - Parameter archiveData: The compressed archive data.
    /// - Returns: An array of file names contained in the archive.
    /// - Throws: Any errors that occur during archive reading.
    public func listUpInMultiple(_ archiveData: Data) throws -> [String] {
        let tempStream = try createTemporaryStream()
        defer { try? tempStream.close() }
        
        try writeData(archiveData, to: tempStream)
        _ = try tempStream.seek(toOffset: 0, relativeTo: .start)
        
        let decompressionStream = try createDecompressionStream(readingFrom: tempStream)
        defer { try? decompressionStream.close() }
        
        let decodeStream = try createDecodeStream(readingFrom: decompressionStream)
        defer { try? decodeStream.close() }
        
        var filePaths = [String]()
        while let header = try decodeStream.readHeader() {
            if let path = header.entryPath {
                filePaths.append(path.string)
            }
            
            for field in header {
                if case .blob(let key, let size, _) = field {
                    try skipBlobData(in: decodeStream, key: key, size: Int(size))
                }
            }
        }
        
        return filePaths
    }
    
    // MARK: - File System Operations
    /// Packs multiple files into a compressed archive and writes it to disk.
    /// - Parameters:
    ///   - entries: A dictionary mapping file names to their data.
    ///   - outputPath: The file path where the archive should be written.
    /// - Throws: Any errors that occur during packing or file writing.
    public func packMultipleToFile(_ entries: [String: Data], outputPath: String) throws {
        let archiveData = try packMultiple(entries)
        try archiveData.write(to: URL(fileURLWithPath: outputPath))
    }
    
    /// Extracts a single file from a compressed archive file on disk.
    /// - Parameters:
    ///   - archivePath: The path to the compressed archive file.
    ///   - entryName: The name of the file to extract.
    /// - Returns: The extracted file data.
    /// - Throws: `ArchiveHelperError.fileNotFound` if the file is not found.
    public func unpackFromMultipleFile(_ archivePath: String, entryName: String) throws -> Data {
        let archiveData = try Data(contentsOf: URL(fileURLWithPath: archivePath))
        return try unpackFromMultiple(archiveData, entryName: entryName)
    }
    
    // MARK: - Multiple File Extraction
    /// Extracts all files from a compressed archive.
    /// - Parameter archiveData: The compressed archive data.
    /// - Returns: A dictionary mapping file names to their extracted data.
    /// - Throws: Any errors that occur during extraction.
    public func unpackAllFromMultiple(_ archiveData: Data) throws -> [String: Data] {
        return try unpackFromMultiple(archiveData, entryNames: [])
    }
    
    /// Extracts all files from a compressed archive file on disk.
    /// - Parameter archivePath: The path to the compressed archive file.
    /// - Returns: A dictionary mapping file names to their extracted data.
    /// - Throws: Any errors that occur during file reading or extraction.
    public func unpackAllFromMultipleFile(_ archivePath: String) throws -> [String: Data] {
        let archiveData = try Data(contentsOf: URL(fileURLWithPath: archivePath))
        return try unpackAllFromMultiple(archiveData)
    }
}
