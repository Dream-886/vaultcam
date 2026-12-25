import Foundation
import SwiftUI
import UIKit
import AVFoundation
import Combine
import CryptoKit

/// 加密相册存储：所有媒体都在 App 沙盒 Documents/PrivateVault 下，不写入系统相册。
/// 照片/视频/缩略图/索引全部可选 AES-256-GCM 加密（密钥存 Keychain）。
public final class VaultStore: ObservableObject {
    public static let shared = VaultStore()

    @Published public var items: [VaultItem] = []
    @Published public var isDecoyMode: Bool = false
    @Published public var currentFilter: GalleryTab = .encryptedPhotos

    private var masterKey: SymmetricKey?
    private let vaultURL: URL
    private let thumbURL: URL
    private let indexURL: URL

    private init() {
        let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        self.vaultURL = docs.appendingPathComponent("PrivateVault", isDirectory: true)
        self.thumbURL = vaultURL.appendingPathComponent("thumbs", isDirectory: true)
        self.indexURL = vaultURL.appendingPathComponent("index.enc")
        try? FileManager.default.createDirectory(at: vaultURL, withIntermediateDirectories: true)
        try? FileManager.default.createDirectory(at: thumbURL, withIntermediateDirectories: true)
        setupMasterKey()
        loadIndex()
    }

    // MARK: - 密钥与索引

    private func setupMasterKey() {
        if let keyData = KeychainStore.shared.load(key: "vault_master_key") {
            masterKey = SymmetricKey(data: keyData)
        } else {
            let newKey = SymmetricKey(size: .bits256)
            let keyData = newKey.withUnsafeBytes { Data($0) }
            KeychainStore.shared.save(key: "vault_master_key", data: keyData)
            masterKey = newKey
        }
    }

    public func loadIndex() {
        guard let key = masterKey, FileManager.default.fileExists(atPath: indexURL.path) else { return }
        do {
            let encryptedData = try Data(contentsOf: indexURL)
            let decryptedData = try VaultCrypto.decrypt(encryptedData, key: key)
            let folder = try JSONDecoder().decode(VaultFolder.self, from: decryptedData)
            items = folder.items
        } catch {
            print("Failed to load index: \(error)")
        }
    }

    public func saveIndex() {
        guard let key = masterKey else { return }
        do {
            let folder = VaultFolder(items: items, lastUpdated: Date())
            let data = try JSONEncoder().encode(folder)
            let encrypted = try VaultCrypto.encrypt(data, key: key)
            try encrypted.write(to: indexURL, options: .atomic)
        } catch {
            print("Failed to save index: \(error)")
        }
    }

    // MARK: - 查询（UI 接口）

    /// 按相册筛选返回条目：加密照片 / 加密视频 / 视频 / 回收站 / 收藏。
    public func items(kind: VaultKind?, filter: GalleryTab) -> [VaultItem] {
        if isDecoyMode { return [] }
        return items.filter { item in
            if let kind, item.kind != kind { return false }
            switch filter {
            case .trash: return item.isTrashed
            case .favorites: return !item.isTrashed && item.favorite
            case .encryptedPhotos: return !item.isTrashed && item.kind == .photo
            case .encryptedVideos, .videos: return !item.isTrashed && item.kind == .video
            }
        }.sorted { $0.createdAt > $1.createdAt }
    }

    public func toggleFavorite(_ id: UUID) {
        guard let idx = items.firstIndex(where: { $0.id == id }) else { return }
        items[idx].favorite.toggle()
        saveIndex()
    }

    /// 普通列表删除 = 移到回收站；回收站里再删 = 彻底删除。
    public func delete(_ id: UUID) {
        guard let idx = items.firstIndex(where: { $0.id == id }) else { return }
        if items[idx].isTrashed {
            purge(items[idx])
        } else {
            items[idx].isTrashed = true
            saveIndex()
        }
    }

    public func restore(_ id: UUID) {
        guard let idx = items.firstIndex(where: { $0.id == id }) else { return }
        items[idx].isTrashed = false
        saveIndex()
    }

    public func purge(_ item: VaultItem) {
        try? FileManager.default.removeItem(at: vaultURL.appendingPathComponent(item.fileName))
        if let thumb = item.thumbnailFileName {
            try? FileManager.default.removeItem(at: thumbURL.appendingPathComponent(thumb))
        }
        items.removeAll { $0.id == item.id }
        saveIndex()
    }

    public func purgeAllTrash() {
        for item in items where item.isTrashed { purge(item) }
    }

    // MARK: - 写入

    /// 保存照片（已加密/普通都只进 App 沙盒，不写系统相册）。
    public func savePhoto(data: Data, toVault encrypted: Bool) {
        let id = UUID()
        let fileName = "\(id.uuidString).dat"
        let fileURL = vaultURL.appendingPathComponent(fileName)
        do {
            if encrypted {
                guard let key = masterKey else { return }
                try VaultCrypto.encrypt(data, key: key).write(to: fileURL, options: .atomic)
            } else {
                try data.write(to: fileURL, options: .atomic)
            }
            var thumbName: String? = nil
            if let img = UIImage(data: data), let thumbData = makeThumbnailData(img) {
                let tName = "\(id.uuidString)_t.dat"
                if let key = masterKey {
                    if let enc = try? VaultCrypto.encrypt(thumbData, key: key) {
                        try? enc.write(to: thumbURL.appendingPathComponent(tName), options: .atomic)
                        thumbName = tName
                    }
                }
            }
            let item = VaultItem(id: id, kind: .photo, fileName: fileName, sizeBytes: Int64(data.count), thumbnailFileName: thumbName)
            items.append(item)
            saveIndex()
        } catch {
            print("Save photo error: \(error)")
        }
    }

    /// 保存视频：加密模式用分块加密写入，完成后删除临时明文。
    public func saveVideo(tempURL: URL, toVault encrypted: Bool) {
        let id = UUID()
        let fileName = "\(id.uuidString).dat"
        let fileURL = vaultURL.appendingPathComponent(fileName)
        do {
            var thumbName: String? = nil
            if let thumbData = makeVideoThumbnailData(url: tempURL) {
                let tName = "\(id.uuidString)_t.dat"
                if let key = masterKey, let enc = try? VaultCrypto.encrypt(thumbData, key: key) {
                    try? enc.write(to: thumbURL.appendingPathComponent(tName), options: .atomic)
                    thumbName = tName
                }
            }
            if encrypted {
                guard let key = masterKey else { return }
                try VaultCrypto.encryptFile(inputURL: tempURL, outputURL: fileURL, key: key)
                try? FileManager.default.removeItem(at: tempURL)
            } else {
                try FileManager.default.moveItem(at: tempURL, to: fileURL)
            }
            let attrs = try? FileManager.default.attributesOfItem(atPath: fileURL.path)
            let size = (attrs?[.size] as? Int64) ?? 0
            let duration = videoDuration(url: fileURL)
            let item = VaultItem(id: id, kind: .video, fileName: fileName, duration: duration, sizeBytes: size, thumbnailFileName: thumbName)
            items.append(item)
            saveIndex()
        } catch {
            print("Save video error: \(error)")
        }
    }

    // MARK: - 读取 / 缩略图 / 导出

    public func thumbnail(for item: VaultItem) -> UIImage? {
        guard !isDecoyMode else { return nil }
        guard let thumbName = item.thumbnailFileName else { return nil }
        guard let key = masterKey,
              let enc = try? Data(contentsOf: thumbURL.appendingPathComponent(thumbName)),
              let dec = try? VaultCrypto.decrypt(enc, key: key) else { return nil }
        return UIImage(data: dec)
    }

    /// 一次性解密到临时目录（用于查看/分享），调用方用完后调用 cleanupExport 删除明文。
    public func exportURL(for item: VaultItem) -> URL? {
        guard !isDecoyMode, let key = masterKey else { return nil }
        let sourceURL = vaultURL.appendingPathComponent(item.fileName)
        let ext = item.kind == .photo ? "jpg" : "mp4"
        let tmpURL = FileManager.default.temporaryDirectory.appendingPathComponent("vcexport_\(UUID().uuidString).\(ext)")
        do {
            let head = try FileHandle(forReadingFrom: sourceURL).read(upToCount: 4) ?? Data()
            let isEncrypted = head == "VLT1".data(using: .utf8)
            if isEncrypted {
                try VaultCrypto.decryptFile(inputURL: sourceURL, outputURL: tmpURL, key: key)
            } else {
                try FileManager.default.copyItem(at: sourceURL, to: tmpURL)
            }
            return tmpURL
        } catch {
            print("Export error: \(error)")
            return nil
        }
    }

    public func cleanupExport(_ url: URL?) {
        guard let url else { return }
        try? FileManager.default.removeItem(at: url)
    }

    /// 清理临时导出文件和缩略图以外不再使用的临时文件。
    public func clearCache() {
        let tmp = FileManager.default.temporaryDirectory
        if let files = try? FileManager.default.contentsOfDirectory(at: tmp, includingPropertiesForKeys: nil) {
            for f in files where f.lastPathComponent.hasPrefix("vcexport_") {
                try? FileManager.default.removeItem(at: f)
            }
        }
    }

    /// 相册占用（用于首页/设置展示）。
    public func vaultSize() -> Int64 {
        guard !isDecoyMode else { return 0 }
        return items.reduce(0) { $0 + $1.sizeBytes }
    }

    /// 设备真实存储剩余/总量。
    public func storageUsage() -> (used: Int64, total: Int64) {
        let url = URL(fileURLWithPath: NSHomeDirectory())
        if let values = try? url.resourceValues(forKeys: [.volumeTotalCapacityKey, .volumeAvailableCapacityForImportantUsageKey]),
           let total = values.volumeTotalCapacity {
            let free = Int64(values.volumeAvailableCapacityForImportantUsage ?? 0)
            return (max(0, Int64(total) - free), Int64(total))
        }
        return (0, 0)
    }

    /// 诱饵模式：解锁后打开空相册（真实数据不显示也不删除）。
    public func setDecoy(_ decoy: Bool) {
        isDecoyMode = decoy
    }

    // MARK: - 缩略图生成

    private func makeThumbnailData(_ image: UIImage) -> Data? {
        let maxSide: CGFloat = 360
        let scale = min(1, maxSide / max(image.size.width, image.size.height))
        let newSize = CGSize(width: image.size.width * scale, height: image.size.height * scale)
        let renderer = UIGraphicsImageRenderer(size: newSize)
        let out = renderer.image { _ in image.draw(in: CGRect(origin: .zero, size: newSize)) }
        return out.jpegData(compressionQuality: 0.7)
    }

    private func makeVideoThumbnailData(url: URL) -> Data? {
        let asset = AVAsset(url: url)
        let generator = AVAssetImageGenerator(asset: asset)
        generator.appliesPreferredTrackTransform = true
        let time = CMTime(seconds: 0.1, preferredTimescale: 600)
        guard let cg = try? generator.copyCGImage(at: time, actualTime: nil) else { return nil }
        let image = UIImage(cgImage: cg)
        return makeThumbnailData(image)
    }

    private func videoDuration(url: URL) -> TimeInterval? {
        let asset = AVAsset(url: url)
        let seconds = CMTimeGetSeconds(asset.duration)
        return seconds.isFinite ? seconds : nil
    }
}
