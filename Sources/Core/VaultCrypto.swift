import Foundation
import CryptoKit

public class VaultCrypto {
    private static let magic = "VLT1".data(using: .utf8)!
    private static let version: UInt32 = 1
    private static let blockSize = 1024 * 1024 // 1MB 分块

    /// 对数据进行 AES-256-GCM 加密并返回封装后的二进制数据
    public static func encrypt(_ data: Data, key: SymmetricKey) throws -> Data {
        let sealedBox = try AES.GCM.seal(data, using: key)
        var result = Data()
        result.append(magic)
        result.append(withUnsafeBytes(of: version.littleEndian) { Data($0) })
        result.append(withUnsafeBytes(of: UInt32(sealedBox.combined!.count).littleEndian) { Data($0) })
        result.append(sealedBox.combined!)
        return result
    }

    /// 解密封装的二进制数据
    public static func decrypt(_ data: Data, key: SymmetricKey) throws -> Data {
        guard data.count >= 12 else { throw VaultError.invalidFormat }
        let magicPart = data.prefix(4)
        if magicPart != magic { throw VaultError.invalidFormat }
        
        let size = data.subdata(in: 8..<12).withUnsafeBytes { $0.load(as: UInt32.self).littleEndian }
        let sealedData = data.subdata(in: 12..<12 + Int(size))
        let sealedBox = try AES.GCM.SealedBox(combined: sealedData)
        return try AES.GCM.open(sealedBox, using: key)
    }

    /// 流式加密：将大文件分块加密写入目标 URL
    public static func encryptFile(inputURL: URL, outputURL: URL, key: SymmetricKey) throws {
        let inputHandle = try FileHandle(forReadingFrom: inputURL)
        defer { try? inputHandle.close() }
        
        if FileManager.default.fileExists(atPath: outputURL.path) {
            try FileManager.default.removeItem(at: outputURL)
        }
        FileManager.default.createFile(atPath: outputURL.path, contents: nil)
        let outputHandle = try FileHandle(forWritingTo: outputURL)
        defer { try? outputHandle.close() }

        while let chunk = try inputHandle.read(upToCount: blockSize), !chunk.isEmpty {
            let encryptedChunk = try encrypt(chunk, key: key)
            try outputHandle.write(contentsOf: encryptedChunk)
        }
    }

    /// 流式解密：逐块读取 "VLT1 + version(4) + size(4) + sealedBox" 并解密写入目标 URL
    public static func decryptFile(inputURL: URL, outputURL: URL, key: SymmetricKey) throws {
        let inputHandle = try FileHandle(forReadingFrom: inputURL)
        defer { try? inputHandle.close() }

        if FileManager.default.fileExists(atPath: outputURL.path) {
            try FileManager.default.removeItem(at: outputURL)
        }
        FileManager.default.createFile(atPath: outputURL.path, contents: nil)
        let outputHandle = try FileHandle(forWritingTo: outputURL)
        defer { try? outputHandle.close() }

        var readAny = false
        while true {
            // 每块：magic(4) + version(4) + size(4) + sealedBox(size)
            guard let header = try inputHandle.read(upToCount: 12), header.count == 12 else { break }
            guard header.prefix(4) == magic else { throw VaultError.invalidFormat }
            let size = header.subdata(in: 8..<12).withUnsafeBytes { $0.load(as: UInt32.self).littleEndian }
            guard let sealedData = try inputHandle.read(upToCount: Int(size)), sealedData.count == Int(size) else {
                throw VaultError.decryptionFailed
            }
            let box = try AES.GCM.SealedBox(combined: sealedData)
            let plain = try AES.GCM.open(box, using: key)
            try outputHandle.write(contentsOf: plain)
            readAny = true
        }
        if !readAny { throw VaultError.invalidFormat }
    }

    public enum VaultError: Error {
        case invalidFormat
        case decryptionFailed
    }
}
