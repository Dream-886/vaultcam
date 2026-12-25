import SwiftUI
import UIKit
import Combine

/// 加密相册页：加密照片 / 加密视频 / 回收站 / 收藏 四个筛选的网格。
/// 数据来自 VaultStore（小肥鱼提供）：items(kind:filter:)、thumbnail(for:)、toggleFavorite、delete、restore。
struct GalleryView: View {
    @EnvironmentObject private var store: VaultStore
    @State private var filter: GalleryTab = .encryptedPhotos
    @State private var items: [VaultItem] = []
    @State private var selecting = false
    @State private var selected = Set<UUID>()
    @State private var detail: VaultItem?
    @State private var showExportConfirm = false

    private var title: String {
        switch filter {
        case .encryptedPhotos: return "加密照片"
        case .encryptedVideos: return "加密视频"
        case .videos: return "视频"
        case .trash: return "回收站"
        case .favorites: return "收藏"
        }
    }

    var body: some View {
        VStack(spacing: 0) {
            Picker("筛选", selection: $filter) {
                Text("加密照片").tag(GalleryTab.encryptedPhotos)
                Text("加密视频").tag(GalleryTab.encryptedVideos)
                Text("视频").tag(GalleryTab.videos)
                Text("回收站").tag(GalleryTab.trash)
                Text("收藏").tag(GalleryTab.favorites)
            }
            .pickerStyle(.segmented)
            .padding(.horizontal)
            .padding(.top, 8)

            HStack {
                Text("\(items.count) 项")
                    .font(.system(size: 13)).foregroundStyle(.secondary)
                Spacer()
                Button(selecting ? "取消" : "选择") {
                    selecting.toggle()
                    if !selecting { selected.removeAll() }
                }
                .font(.system(size: 14))
                if selecting {
                    Button(action: deleteSelected) { Image(systemName: "trash") }
                        .foregroundStyle(.red)
                    Button(action: { exportSelected() }) { Image(systemName: "square.and.arrow.up") }
                }
            }
            .padding(.horizontal).padding(.vertical, 8)

            if items.isEmpty {
                Spacer()
                VStack(spacing: 10) {
                    Image(systemName: "lock.open").font(.system(size: 40)).foregroundStyle(.tertiary)
                    Text("这里还没有内容").foregroundStyle(.secondary)
                }
                Spacer()
            } else {
                ScrollView {
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 104), spacing: 4)], spacing: 4) {
                        ForEach(items) { item in
                            ThumbCell(item: item, selecting: selecting, isSelected: selected.contains(item.id))
                                .onTapGesture {
                                    if selecting { toggle(item.id) } else { detail = item }
                                }
                                .contextMenu {
                                    Button(item.favorite ? "取消收藏" : "收藏") { store.toggleFavorite(item.id) }
                                    if filter == .trash { Button("恢复") { store.restore(item.id) } }
                                    Button("删除", role: .destructive) { store.delete(item.id) }
                                }
                        }
                    }
                    .padding(.horizontal, 4)
                }
            }
        }
        .navigationTitle(title)
        .onAppear {
            if let target = GalleryRouter.target {
                filter = target
                GalleryRouter.target = nil
            }
            reload()
        }
        .onChange(of: filter) { _ in reload() }
        .onReceive(store.$items) { _ in reload() }
        .sheet(item: $detail) { item in
            MediaDetailView(item: item)
        }
    }

    private func reload() {
        // VaultStore 接口（小肥鱼）：items(kind:filter:) 返回对应筛选的条目
        let kind: VaultKind? = (filter == .encryptedVideos || filter == .videos) ? .video : .photo
        items = store.items(kind: kind, filter: filter)
    }

    private func toggle(_ id: UUID) {
        if selected.contains(id) { selected.remove(id) } else { selected.insert(id) }
    }

    private func deleteSelected() {
        for id in selected { store.delete(id) }
        selected.removeAll(); selecting = false; reload()
    }

    private func exportSelected() {
        // 导出 = 一次性解密到临时文件后交给系统分享；分享完成由调用方 cleanupExport
        showExportConfirm = true
    }
}

/// 缩略图单元（缩略图同样是加密存储，取图走 VaultStore.thumbnail）。
struct ThumbCell: View {
    let item: VaultItem
    let selecting: Bool
    let isSelected: Bool

    var body: some View {
        ZStack(alignment: .topTrailing) {
            Group {
                if let img = VaultStore.shared.thumbnail(for: item) {
                    Image(uiImage: img).resizable().aspectRatio(contentMode: .fill)
                } else {
                    RoundedRectangle(cornerRadius: 6)
                        .fill(.gray.opacity(0.15))
                        .overlay(Image(systemName: item.kind == .video ? "play.fill" : "photo")
                            .foregroundStyle(.secondary))
                }
            }
            .frame(width: 104, height: 104)
            .clipShape(RoundedRectangle(cornerRadius: 6))

            if item.kind == .video {
                Image(systemName: "play.circle.fill")
                    .font(.system(size: 22)).foregroundStyle(.white.opacity(0.9))
                    .shadow(radius: 2)
                    .frame(width: 104, height: 104)
            }
            if selecting {
                Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                    .font(.system(size: 20))
                    .foregroundStyle(isSelected ? .white : .white.opacity(0.7))
                    .padding(4)
            }
            if item.favorite {
                Image(systemName: "star.fill").font(.system(size: 12))
                    .foregroundStyle(.yellow).padding(4)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
    }
}