//
//  AAHelperTests.swift
//  AAHelperTests
//
//  Created by TAKAHASHI, Kyohei (kcrt) on 2025/02/23.
//

import Testing
@testable import AAHelper

struct AAHelperTests {

    @Test func compress_decompress_simpledata() async throws {
        let aah = ArchiveHelper()
        let data = Data(repeating: 65 /* 'A' */, count: 1024 * 1024)
        let compressedData = try aah.compress(data)
        #expect(compressedData.count < data.count)
        let decompressedData = try aah.decompress(compressedData)
        #expect(data == decompressedData)
    }
    
    @Test func compress_decompress_randomdata() async throws {
        let aah = ArchiveHelper()
        let data_uint8 = (0..<(1024 * 1024)).map { _ in UInt8.random(in: 0...255) }
        let data = Data(data_uint8)
        let compressedData = try aah.compress(data)
        // This is not guaranteend: #expect(compressedData.count < data.count)
        let decompressedData = try aah.decompress(compressedData)
        #expect(data == decompressedData)
    }
    
    @Test func compress_decompress_emptydata() async throws {
        let aah = ArchiveHelper()
        let data: Data = Data([])
        let compressedData = try aah.compress(data)
        let decompressedData = try aah.decompress(compressedData)
        #expect(decompressedData.isEmpty)
    }
    
    @Test func compress_decompress_multiple_entries() async throws {
        let aah = ArchiveHelper()
        let dataA = Data(repeating: 65 /* 'A' */, count: 1024 * 1024)
        let dataB = Data(repeating: 66 /* 'B' */, count: 1024 * 1024)
        let dataC = Data(repeating: 67 /* 'C' */, count: 1024 * 1024)
        
        let entries = ["a": dataA, "b": dataB, "c": dataC]
        let compressedData = try aah.packMultiple(entries)
        
        let entryNames = try aah.listUpInMultiple(compressedData)
        #expect(entryNames.sorted() == ["a", "b", "c"])
        
        #expect(try aah.unpackFromMultiple(compressedData, entryName: "b") == dataB)
        #expect(try aah.unpackFromMultiple(compressedData, entryName: "c") == dataC)
        #expect(try aah.unpackFromMultiple(compressedData, entryName: "a") == dataA)
    }
    
    @Test func unpack_all_from_multiple() async throws {
        let aah = ArchiveHelper()
        let dataA = Data(repeating: 65 /* 'A' */, count: 1024 * 1024)
        let dataB = Data(repeating: 66 /* 'B' */, count: 1024 * 1024)
        let dataC = Data(repeating: 67 /* 'C' */, count: 1024 * 1024)
        
        let entries = ["a": dataA, "b": dataB, "c": dataC]
        let compressedData = try aah.packMultiple(entries)
        
        let extractedEntries = try aah.unpackAllFromMultiple(compressedData)
        #expect(extractedEntries.count == entries.count)
        #expect(extractedEntries["a"] == dataA)
        #expect(extractedEntries["b"] == dataB)
        #expect(extractedEntries["c"] == dataC)
    }

}
