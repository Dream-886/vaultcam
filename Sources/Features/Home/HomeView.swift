import SwiftUI

/// 首页：伪装成「文档/媒体管理工具」的壳。
/// 分组入口打开对应伪装场景；媒体管理入口进相册/相机；底部显示当前相机规格。
struct HomeView: View {
    @EnvironmentObject private var camera: CameraViewModel
    @State private var storageUsed: Int64 = 0
    @State private var storageTotal: Int64 = 0
    @AppStorage("vc.showDocuments") private var showDocuments = true
    @AppStorage("vc.showMedia") private var showMedia = true
    @AppStorage("vc.showScenes") private var showScenes = true
    @AppStorage("vc.whiteHomeText") private var whiteHomeText = true

    private var greeting: String {
        let hour = Calendar.current.component(.hour, from: Date())
        switch hour {
        case 5..<11: return "上午好"
        case 11..<13: return "中午好"
        case 13..<18: return "下午好"
        default: return "晚上好"
        }
    }

    var body: some View {
        NavigationStack {
            ZStack {
                // 紫蓝渐变背景（参考主人截图）
                LinearGradient(colors: [Color(red: 0.42, green: 0.35, blue: 0.9),
                                        Color(red: 0.35, green: 0.5, blue: 0.95)],
                               startPoint: .topLeading, endPoint: .bottomTrailing)
                    .ignoresSafeArea()

                ScrollView {
                    VStack(spacing: 20) {
                        header
                        if showDocuments { glassGroup(title: "文档管理", items: docItems) }
                        if showMedia { glassGroup(title: "媒体管理", items: mediaItems) }
                        if showScenes { glassGroup(title: "场景相机，安全拍摄", items: sceneItems, badge: "当前可体验") }
                        cameraSpecBar
                    }
                    .padding(.horizontal, 16)
                    .padding(.bottom, 96)
                }
            }
            .toolbar(.hidden, for: .navigationBar)
            .overlay(alignment: .bottom) { bottomTabs }
        }
        .onAppear(perform: loadStorage)
    }

    // MARK: - 顶部状态

    private var header: some View {
        VStack(spacing: 12) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text(storageText)
                        .font(.system(size: 13))
                        .foregroundStyle(.white.opacity(0.8))
                    ProgressView(value: storageFraction)
                        .tint(.white)
                        .frame(width: 140)
                    Text(greeting)
                        .font(.system(size: 26, weight: .bold))
                        .foregroundStyle(whiteHomeText ? .white : .primary)
                }
                Spacer()
                HStack(spacing: 14) {
                    iconButton("gearshape") { AppRoute.shared.tab = .settings }
                    iconButton("questionmark.circle") { showHelp = true }
                }
            }
            .padding(18)
            .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 24))
        }
    }

    private var storageText: String {
        let used = ByteCountFormatter.string(fromByteCount: storageUsed, countStyle: .file)
        let total = storageTotal > 0
            ? ByteCountFormatter.string(fromByteCount: storageTotal, countStyle: .file)
            : "255.86 GB"
        return "\(used) / \(total)"
    }

    private var storageFraction: Double {
        storageTotal > 0 ? Double(storageUsed) / Double(storageTotal) : 0.36
    }

    private func iconButton(_ name: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: name)
                .font(.system(size: 17))
                .foregroundStyle(whiteHomeText ? .white : .primary)
                .frame(width: 34, height: 34)
                .background(.white.opacity(0.18), in: Circle())
        }
    }

    // MARK: - 玻璃分组卡片

    private struct GroupItem: Identifiable {
        let id = UUID()
        let title: String
        let icon: String
        let color: Color
        let action: () -> Void
    }

    @State private var showHelp = false

    private var docItems: [GroupItem] {
        [
            .init(title: "银行卡", icon: "creditcard", color: .orange) { DisguiseRouter.open(.payment) },
            .init(title: "账户", icon: "person.text.rectangle", color: .blue) { DisguiseRouter.open(.payment) },
            .init(title: "日记", icon: "book.closed", color: .brown) { DisguiseRouter.open(.notes) },
            .init(title: "备忘录", icon: "note.text", color: .indigo) { DisguiseRouter.open(.notes) },
        ]
    }

    private var mediaItems: [GroupItem] {
        [
            .init(title: "加密照片", icon: "photo.on.rectangle.angled", color: .pink) { GalleryRouter.open(.encryptedPhotos) },
            .init(title: "加密视频", icon: "film.stack", color: .purple) { GalleryRouter.open(.encryptedVideos) },
            .init(title: "视频", icon: "play.rectangle", color: .teal) { GalleryRouter.open(.videos) },
            .init(title: "相机", icon: "camera.viewfinder", color: .mint) { AppRoute.shared.tab = .camera },
        ]
    }

    private var sceneItems: [GroupItem] {
        [
            .init(title: "网页", icon: "globe", color: .blue) { DisguiseRouter.open(.browser) },
            .init(title: "拼图", icon: "puzzlepiece.extension", color: .orange) { DisguiseRouter.open(.puzzle) },
            .init(title: "锁屏", icon: "lock.screen", color: .gray) { DisguiseRouter.open(.lockScreen) },
            .init(title: "图片浏览", icon: "photo.artframe", color: .cyan) { DisguiseRouter.open(.photoBrowser) },
            .init(title: "视频", icon: "play.tv", color: .red) { DisguiseRouter.open(.browser) },
            .init(title: "收款", icon: "qrcode.viewfinder", color: .green) { DisguiseRouter.open(.payment) },
            .init(title: "计算器", icon: "plus.forwardslash.minus", color: .yellow) { DisguiseRouter.open(.calculator) },
        ]
    }

    private func glassGroup(title: String, items: [GroupItem], badge: String? = nil) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text(title)
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(whiteHomeText ? .white : .primary)
                if let badge {
                    Text(badge)
                        .font(.system(size: 11))
                        .padding(.horizontal, 8).padding(.vertical, 3)
                        .background(.white.opacity(0.25), in: Capsule())
                        .foregroundStyle(whiteHomeText ? .white : .primary)
                }
                Spacer()
            }
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 76), spacing: 12)], spacing: 12) {
                ForEach(items) { item in
                    Button(action: item.action) {
                        VStack(spacing: 8) {
                            Image(systemName: item.icon)
                                .font(.system(size: 22))
                                .foregroundStyle(item.color)
                                .frame(width: 46, height: 46)
                                .background(.white.opacity(0.92), in: RoundedRectangle(cornerRadius: 14))
                            Text(item.title)
                                .font(.system(size: 12))
                                .foregroundStyle(whiteHomeText ? .white : .primary)
                                .lineLimit(1)
                        }
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 24))
    }

    // MARK: - 底部相机规格条 + Tab

    private var cameraSpecBar: some View {
        HStack(spacing: 8) {
            Circle().frame(width: 8, height: 8).foregroundStyle(.green)
            Text("\(camera.resolutionLabel)·\(camera.fpsLabel)  不限时  \(camera.isRecording ? "录制中" : "普通相机")")
                .font(.system(size: 13))
                .foregroundStyle(.white.opacity(0.9))
            Spacer()
        }
        .padding(.horizontal, 16).padding(.vertical, 12)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 18))
    }

    private var bottomTabs: some View {
        HStack(spacing: 0) {
            tabButton("house.fill", "首页", active: AppRoute.shared.tab == .home) { AppRoute.shared.tab = .home }
            tabButton("camera.fill", "相机", active: AppRoute.shared.tab == .camera) { AppRoute.shared.tab = .camera }
            tabButton("photo.on.rectangle", "相册", active: AppRoute.shared.tab == .gallery) { GalleryRouter.open(.encryptedPhotos) }
            tabButton("gearshape.fill", "设置", active: AppRoute.shared.tab == .settings) { AppRoute.shared.tab = .settings }
        }
        .padding(.vertical, 10)
        .background(.ultraThinMaterial)
        .clipShape(RoundedRectangle(cornerRadius: 26))
        .padding(.horizontal, 24)
        .padding(.bottom, 8)
    }

    private func tabButton(_ icon: String, _ title: String, active: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(spacing: 3) {
                Image(systemName: icon).font(.system(size: 19))
                Text(title).font(.system(size: 10))
            }
            .foregroundStyle(active ? .white : .white.opacity(0.55))
            .frame(maxWidth: .infinity)
        }
        .buttonStyle(.plain)
    }

    private func loadStorage() {
        // 设备可用容量（示例回退值仅为展示）
        if let values = try? resourceValuesForURL() {
            storageTotal = values.0
            storageUsed = max(0, values.0 - values.1)
        }
    }

    private func resourceValuesForURL() throws -> (Int64, Int64)? {
        let url = URL(fileURLWithPath: NSHomeDirectory())
        let values = try url.resourceValues(forKeys: [.volumeTotalCapacityKey, .volumeAvailableCapacityForImportantUsageKey])
        return (Int64(values.volumeTotalCapacity ?? 0), Int64(values.volumeAvailableCapacityForImportantUsage ?? 0))
    }
}