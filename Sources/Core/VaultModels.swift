import Foundation

public enum VaultKind: String, Codable, CaseIterable {
    case photo = "photo"
    case video = "video"
}

public struct VaultItem: Codable, Identifiable, Equatable {
    public let id: UUID
    public let kind: VaultKind
    public let fileName: String
    public let createdAt: Date
    public var duration: TimeInterval?
    public var favorite: Bool
    public var isTrashed: Bool
    public let sizeBytes: Int64
    public var thumbnailFileName: String?

    public init(id: UUID = UUID(), kind: VaultKind, fileName: String, createdAt: Date = Date(), duration: TimeInterval? = nil, favorite: Bool = false, isTrashed: Bool = false, sizeBytes: Int64 = 0, thumbnailFileName: String? = nil) {
        self.id = id
        self.kind = kind
        self.fileName = fileName
        self.createdAt = createdAt
        self.duration = duration
        self.favorite = favorite
        self.isTrashed = isTrashed
        self.sizeBytes = sizeBytes
        self.thumbnailFileName = thumbnailFileName
    }
}

public struct VaultFolder: Codable {
    public var items: [VaultItem]
    public var lastUpdated: Date
}
