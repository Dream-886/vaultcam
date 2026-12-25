import SwiftUI

/// 图锁风格的设置入口。所有开关使用 AppStorage，重启后仍保留。
struct SettingsView: View {
    @AppStorage("vc.photo16x9") private var photo16x9 = false
    @AppStorage("vc.defaultEncryptedVideo") private var defaultEncryptedVideo = false
    @AppStorage("vc.forceLandscape") private var forceLandscape = false
    @AppStorage("vc.resolutionIndex") private var resolutionIndex = 2
    @AppStorage("vc.fpsIndex") private var fpsIndex = 0
    @AppStorage("vc.gestureType") private var gestureType = 0
    @AppStorage("vc.showGestureHint") private var showGestureHint = true
    @AppStorage("vc.sceneSelfieCamera") private var sceneSelfieCamera = false
    @AppStorage("vc.sceneQuickStart") private var sceneQuickStart = false
    @AppStorage("vc.sceneTapCapture") private var sceneTapCapture = true
    @AppStorage("vc.sceneDisableSwipeExit") private var sceneDisableSwipeExit = false
    @AppStorage("vc.sceneAutoRecord") private var sceneAutoRecord = true
    @AppStorage("vc.burstInterval") private var burstInterval = 10
    @AppStorage("vc.timerDuration") private var timerDuration = 600
    @AppStorage("vc.normalSegmentMinutes") private var normalSegmentMinutes = 60
    @AppStorage("vc.encryptedSegmentMinutes") private var encryptedSegmentMinutes = 15
    @AppStorage("vc.showDocuments") private var showDocuments = true
    @AppStorage("vc.showMedia") private var showMedia = true
    @AppStorage("vc.showScenes") private var showScenes = true
    @AppStorage("vc.hideUnlockWGBP") private var hideUnlockWGBP = false
    @AppStorage("vc.whiteHomeText") private var whiteHomeText = true
    @AppStorage("vc.disguiseEnabled") private var disguiseEnabled = false
    @AppStorage("vc.oneTapRecord") private var oneTapRecord = false
    @AppStorage("vc.oneTapBurst") private var oneTapBurst = false
    @AppStorage("vc.launchMode") private var launchMode = "unlock"

    static let resolutions = ["288P", "480P", "720P", "720Px", "2K", "4K"]
    static let fps = ["30fps", "60fps", "120fps", "240fps"]
    static let gestures = ["双击屏幕", "长按屏幕", "音量键", "角落热区"]

    var body: some View {
        Form {
            accountSection
            NavigationLink("个性化主页") { PersonalizationSettingsView() }
            NavigationLink("App 启动设置") { LaunchSettingsView() }
            NavigationLink("相机设置") { CameraSettingsDetailView() }
            NavigationLink("场景相机设置") { SceneCameraSettingsView() }
            NavigationLink("安全设置") { SecuritySettingsView() }
            storageSection
        }
        .navigationTitle("设置")
    }

    private var accountSection: some View {
        Section {
            HStack(spacing: 14) {
                Text("free")
                    .font(.system(size: 14, weight: .bold))
                    .frame(width: 52, height: 52)
                    .background(.purple.opacity(0.16), in: Circle())
                VStack(alignment: .leading, spacing: 3) {
                    Text("尊贵的免费用户").font(.headline)
                    Text("感谢您的使用").font(.caption).foregroundStyle(.secondary)
                }
                Spacer()
            }
            Button("激活") {}
            Button("开通 VIP") {}
            Button("开通 Super") {}
            Button("恢复开通") {}
        } header: {
            Text("我的权限")
        }
    }

    private var storageSection: some View {
        Section("存储") {
            Button("清除缓存", role: .destructive) { clearCache() }
            Text("缩略图缓存与临时解密文件，不会删除相册内容。")
                .font(.caption).foregroundStyle(.secondary)
        }
    }

    private func clearCache() {
        let directory = FileManager.default.temporaryDirectory
        guard let items = try? FileManager.default.contentsOfDirectory(at: directory, includingPropertiesForKeys: nil) else { return }
        for file in items where file.pathExtension == "vcexport" { try? FileManager.default.removeItem(at: file) }
    }
}

private struct CameraSettingsDetailView: View {
    @AppStorage("vc.photo16x9") private var photo16x9 = false
    @AppStorage("vc.defaultEncryptedVideo") private var defaultEncryptedVideo = false
    @AppStorage("vc.forceLandscape") private var forceLandscape = false
    @AppStorage("vc.resolutionIndex") private var resolutionIndex = 2
    @AppStorage("vc.fpsIndex") private var fpsIndex = 0
    @AppStorage("vc.timerDuration") private var timerDuration = 600
    @AppStorage("vc.normalSegmentMinutes") private var normalSegmentMinutes = 60
    @AppStorage("vc.encryptedSegmentMinutes") private var encryptedSegmentMinutes = 15
    private let resolutions = ["288P", "480P", "720P", "720Px", "2K", "4K"]
    private let fps = ["30fps", "60fps", "120fps", "240fps"]

    var body: some View {
        Form {
            Section("照片") {
                Toggle("拍摄 16:9 照片", isOn: $photo16x9)
                Text("默认拍摄 4:3 照片，打开后拍摄 16:9 照片。").font(.caption).foregroundStyle(.secondary)
            }
            Section("视频") {
                Picker("默认录制", selection: $defaultEncryptedVideo) {
                    Text("普通视频").tag(false)
                    Text("加密视频").tag(true)
                }.pickerStyle(.segmented)
                Toggle("开启强制横屏录制", isOn: $forceLandscape)
                indexedPicker("视频录制分辨率", values: resolutions, selection: $resolutionIndex)
                indexedPicker("视频帧率", values: fps, selection: $fpsIndex)
                Text(defaultEncryptedVideo ? "加密视频离开应用后需要解密才能播放。" : "普通视频适合高清和高帧率录制。").font(.caption).foregroundStyle(.secondary)
            }
            Section("分段与定时") {
                Picker("定时录像时长", selection: $timerDuration) {
                    Text("10 秒").tag(10); Text("10 分钟").tag(600); Text("30 分钟").tag(1800); Text("60 分钟").tag(3600)
                }
                Picker("普通视频单段时长", selection: $normalSegmentMinutes) {
                    Text("5 分钟").tag(5); Text("30 分钟").tag(30); Text("60 分钟").tag(60)
                }
                Picker("加密视频单段时长", selection: $encryptedSegmentMinutes) {
                    Text("1 分钟").tag(1); Text("10 分钟").tag(10); Text("15 分钟").tag(15)
                }
                Text("达到预设时长后自动开始下一段录制。").font(.caption).foregroundStyle(.secondary)
            }
        }.navigationTitle("相机设置")
    }

    private func indexedPicker(_ title: String, values: [String], selection: Binding<Int>) -> some View {
        Picker(title, selection: selection) {
            ForEach(values.indices, id: \.self) { index in Text(values[index]).tag(index) }
        }
    }
}

private struct SceneCameraSettingsView: View {
    @AppStorage("vc.sceneSelfieCamera") private var sceneSelfieCamera = false
    @AppStorage("vc.sceneQuickStart") private var sceneQuickStart = false
    @AppStorage("vc.sceneTapCapture") private var sceneTapCapture = true
    @AppStorage("vc.sceneDisableSwipeExit") private var sceneDisableSwipeExit = false
    @AppStorage("vc.sceneAutoRecord") private var sceneAutoRecord = true
    @AppStorage("vc.burstInterval") private var burstInterval = 10

    var body: some View {
        Form {
            Section("场景拍摄") {
                Toggle("场景拍摄使用自拍镜头", isOn: $sceneSelfieCamera)
                Toggle("主页场景相机快速启动", isOn: $sceneQuickStart)
                Toggle("场景相机自动录像", isOn: $sceneAutoRecord)
                Toggle("点击屏幕拍照", isOn: $sceneTapCapture)
                Toggle("禁止手指滑动结束拍摄", isOn: $sceneDisableSwipeExit)
            }
            Section("照片连拍") {
                Picker("连拍时间间隔", selection: $burstInterval) {
                    Text("1 秒").tag(1); Text("10 秒").tag(10); Text("60 秒").tag(60)
                }
                Text("场景相机可选择自拍照片连拍或照片连拍。").font(.caption).foregroundStyle(.secondary)
            }
        }.navigationTitle("场景相机设置")
    }
}

private struct PersonalizationSettingsView: View {
    @AppStorage("vc.showDocuments") private var showDocuments = true
    @AppStorage("vc.showMedia") private var showMedia = true
    @AppStorage("vc.showScenes") private var showScenes = true
    @AppStorage("vc.hideUnlockWGBP") private var hideUnlockWGBP = false
    @AppStorage("vc.whiteHomeText") private var whiteHomeText = true
    @AppStorage("vc.homeBlur") private var homeBlur = 0.35

    var body: some View {
        Form {
            Section("主页功能") {
                Toggle("显示文档管理", isOn: $showDocuments)
                Toggle("显示媒体管理", isOn: $showMedia)
                Toggle("显示场景相机", isOn: $showScenes)
                Toggle("解锁页面隐藏 WGBP", isOn: $hideUnlockWGBP)
            }
            Section("主页外观") {
                Button("设置主页背景图片") {}
                VStack(alignment: .leading) {
                    Text("背景虚化程度：\(homeBlur, specifier: "%.2f")")
                    Slider(value: $homeBlur, in: 0...1)
                }
                Toggle("白色字体", isOn: $whiteHomeText)
            }
        }.navigationTitle("个性化主页")
    }
}

private struct LaunchSettingsView: View {
    @AppStorage("vc.disguiseEnabled") private var disguiseEnabled = false
    @AppStorage("vc.oneTapRecord") private var oneTapRecord = false
    @AppStorage("vc.oneTapBurst") private var oneTapBurst = false
    @AppStorage("vc.launchMode") private var launchMode = "unlock"
    private let modes = ["unlock", "lockScreen", "puzzle", "browser", "photoBrowser", "calculator", "payment"]
    private let labels = ["默认解锁页面", "锁屏模式", "拼图模式", "网页模式", "相册模式", "计算器模式", "收款码"]

    var body: some View {
        Form {
            Section {
                Toggle("启动应用伪装", isOn: $disguiseEnabled)
                Toggle("开启一键录影", isOn: $oneTapRecord)
                Toggle("开启一键连拍", isOn: $oneTapBurst)
                Text("退出后再次启动将进入所选外观。除相册模式外，可从屏幕左侧向右滑动返回解锁页。")
                    .font(.caption).foregroundStyle(.secondary)
            } header: { Text("App 启动设置") }
            Section("启动页面") {
                Picker("默认", selection: $launchMode) {
                    ForEach(Array(zip(modes, labels)), id: \.0) { value, label in Text(label).tag(value) }
                }
            }
        }.navigationTitle("App 启动设置")
    }
}

private struct SecuritySettingsView: View {
    @AppStorage("vc.securityLevel") private var securityLevel = 1
    @AppStorage("vc.autoLockSeconds") private var autoLockSeconds = 30

    var body: some View {
        Form {
            Section("安全级别") {
                Picker("级别", selection: $securityLevel) {
                    Text("低").tag(0); Text("中").tag(1); Text("高").tag(2)
                }.pickerStyle(.segmented)
                Text("高安全级别会要求恢复密钥才能重置密码。错误次数达到限制后自动锁定。")
                    .font(.caption).foregroundStyle(.secondary)
            }
            Section("自动锁定") {
                Picker("后台锁定", selection: $autoLockSeconds) {
                    Text("立即").tag(0); Text("30 秒").tag(30); Text("1 分钟").tag(60); Text("5 分钟").tag(300)
                }
            }
            Section("恢复密钥") {
                NavigationLink("查看恢复密钥") { RecoveryKeyView() }
                Text("恢复密钥用于重置解锁方式，请妥善保管。").font(.caption).foregroundStyle(.secondary)
            }
        }.navigationTitle("安全设置")
    }
}

private struct RecoveryKeyView: View {
    var body: some View {
        ContentUnavailableView("恢复密钥", systemImage: "key.fill", description: Text("恢复密钥由本地安全存储管理。首次设置完成后可在此查看。"))
            .navigationTitle("恢复密钥")
    }
}
