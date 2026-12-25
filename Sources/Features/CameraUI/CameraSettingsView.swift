import SwiftUI

/// 相机设置页（参考主人截图 3）：照片比例、默认录像类型、横屏、分辨率、帧率、手势、解锁、缓存。
/// 设置存 UserDefaults/AppStorage，键名与 CameraViewModel / AppLockManager 约定一致。
struct SettingsView: View {
    @AppStorage("vc.photo16x9") private var photo16x9 = false
    @AppStorage("vc.defaultEncryptedVideo") private var defaultEncryptedVideo = false
    @AppStorage("vc.forceLandscape") private var forceLandscape = false
    @AppStorage("vc.resolutionIndex") private var resolutionIndex = 2      // 0:288P 1:480P 2:720P 3:720Px 4:2K 5:4K
    @AppStorage("vc.fpsIndex") private var fpsIndex = 0                     // 0:30 1:60 2:120 3:240
    @AppStorage("vc.gestureType") private var gestureType = 0               // 0 双击 1 长按 2 音量键 3 角落热区
    @AppStorage("vc.showGestureHint") private var showGestureHint = true

    static let resolutions = ["288P", "480P", "720P", "720Px", "2K", "4K"]
    static let fps = ["30fps", "60fps", "120fps", "240fps"]
    static let gestures = ["双击屏幕", "长按屏幕", "音量键", "角落热区"]

    var body: some View {
        Form {
            Section("照片") {
                Toggle("拍摄 16:9 照片", isOn: $photo16x9)
                Text("默认拍摄 4:3 照片，打开开关后拍摄 16:9 照片")
                    .font(.system(size: 12)).foregroundStyle(.secondary)
            }

            Section("视频") {
                Picker("默认录制", selection: $defaultEncryptedVideo) {
                    Text("普通视频").tag(false)
                    Text("加密视频").tag(true)
                }
                .pickerStyle(.segmented)
                Text(defaultEncryptedVideo
                     ? "加密视频对文件进行加密，拷贝到电脑上也需要解密后才能播放。"
                     : "普通视频单个片段时长长，适合拍摄高清、高帧率视频。")
                    .font(.system(size: 12)).foregroundStyle(.secondary)

                Toggle("开启强制横屏录制", isOn: $forceLandscape)

                VStack(alignment: .leading) {
                    Text("视频录制分辨率：\(Self.resolutions[min(resolutionIndex, 5)])")
                        .font(.system(size: 13))
                    Slider(value: Binding(get: { Double(resolutionIndex) },
                                          set: { resolutionIndex = Int($0) }), in: 0...5, step: 1)
                    HStack {
                        ForEach(Self.resolutions, id: \.self) { Text($0).font(.system(size: 10)) }
                    }
                    .foregroundStyle(.secondary)
                }

                VStack(alignment: .leading) {
                    Text("视频帧率：\(Self.fps[min(fpsIndex, 3)])（120fps 和 240fps 为慢动作）")
                        .font(.system(size: 13))
                    Slider(value: Binding(get: { Double(fpsIndex) },
                                          set: { fpsIndex = Int($0) }), in: 0...3, step: 1)
                    HStack {
                        ForEach(Self.fps, id: \.self) { Text($0).font(.system(size: 10)) }
                    }
                    .foregroundStyle(.secondary)
                }
            }

            Section("隐藏手势") {
                Picker("触发方式", selection: $gestureType) {
                    ForEach(Array(Self.gestures.enumerated()), id: \.offset) { idx, name in
                        Text(name).tag(idx)
                    }
                }
                .pickerStyle(.menu)
                Toggle("显示手势小提示", isOn: $showGestureHint)
            }

            Section("解锁方式") {
                NavigationLink("Face ID / Touch ID") { PlaceholderView("生物识别设置（AppLockManager 提供）") }
                NavigationLink("数字 PIN（6 位）") { PlaceholderView("PIN 设置（AppLockManager 提供）") }
                NavigationLink("图案解锁") { PlaceholderView("图案设置（AppLockManager 提供）") }
                NavigationLink("假密码（诱饵相册）") { PlaceholderView("诱饵 PIN 设置（AppLockManager 提供）") }
                NavigationLink("自动锁定") { PlaceholderView("自动锁定秒数（AppLockManager 提供）") }
            }

            Section("存储") {
                Button("清除缓存", role: .destructive) { clearCache() }
                Text("缩略图缓存与临时解密文件；不会删除相册内容。")
                    .font(.system(size: 12)).foregroundStyle(.secondary)
            }
        }
        .navigationTitle("相机设置")
    }

    private func clearCache() {
        let tmp = FileManager.default.temporaryDirectory
        if let items = try? FileManager.default.contentsOfDirectory(at: tmp, includingPropertiesForKeys: nil) {
            for f in items where f.pathExtension == "vcexport" { try? FileManager.default.removeItem(at: f) }
        }
    }
}

private struct PlaceholderView: View {
    let text: String
    init(_ t: String) { text = t }
    var body: some View {
        VStack(spacing: 10) {
            Image(systemName: "lock.shield").font(.system(size: 36)).foregroundStyle(.secondary)
            Text(text).font(.system(size: 14)).foregroundStyle(.secondary)
                .multilineTextAlignment(.center).padding()
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color(.systemGroupedBackground))
    }
}