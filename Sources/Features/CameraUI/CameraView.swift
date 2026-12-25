import SwiftUI
import UIKit

/// 相机页：预览 + 顶部参数条 + 快门 + 底部模式条 + 最近媒体缩略图。
/// 预览与底层由小肥鱼的 CameraPreviewView / CameraViewModel 提供（接口约定见群消息）。
struct CameraView: View {
    @EnvironmentObject private var camera: CameraViewModel
    @EnvironmentObject private var store: VaultStore
    @State private var showModeSheet = false
    @State private var flashOn = false
    @State private var showBlackScreen = false

    private let modes: [CameraMode] = [
        .photoNormal, .videoNormal, .photoEncrypted, .videoEncrypted,
        .burst, .slowMotion120, .blackPhoto, .blackVideo, .disguise,
    ]

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()

            // 预览层（小肥鱼的 CameraPreviewView，包 AVCaptureVideoPreviewLayer）
            CameraPreviewView(session: camera.previewSession)
                .ignoresSafeArea()

            VStack {
                topBar
                Spacer()
                bottomBar
            }
        }
        .overlay(alignment: .topTrailing) {
            if camera.isRecording { recordingBadge.padding(.top, 54).padding(.trailing, 16) }
        }
        .sheet(isPresented: $showModeSheet) {
            ModeSheetView { mode in camera.setMode(mode); showModeSheet = false }
                .presentationDetents([.medium, .large])
        }
        .sheet(isPresented: $showBlackScreen) {
            BlackScreenCameraView()
        }
        .onAppear { camera.setupSession() }
        .onChange(of: camera.blackScreenActive) { on in showBlackScreen = on }
        .onChange(of: camera.currentMode) { mode in
            if mode == .disguise { DisguiseRouter.open(.calculator) }
        }
    }

    // MARK: 顶部参数条

    private var topBar: some View {
        HStack(spacing: 18) {
            Button { flashOn.toggle(); camera.setFlash(flashOn) } label: {
                Image(systemName: flashOn ? "bolt.fill" : "bolt.slash")
                    .foregroundStyle(flashOn ? .yellow : .white)
            }
            Button { camera.toggleResolution() } label: {
                Text(camera.resolutionLabel).font(.system(size: 13, weight: .medium))
                    .foregroundStyle(.white)
            }
            Button { camera.toggleFPS() } label: {
                Text(camera.fpsLabel).font(.system(size: 13, weight: .medium))
                    .foregroundStyle(.white)
            }
            Spacer()
            Button { camera.switchCamera() } label: {
                Image(systemName: "arrow.triangle.2.circlepath.camera")
                    .font(.system(size: 20)).foregroundStyle(.white)
            }
        }
        .padding(.horizontal, 20)
        .padding(.top, 8)
    }

    private var recordingBadge: some View {
        HStack(spacing: 6) {
            Circle().frame(width: 8, height: 8).foregroundStyle(.red)
            Text(String(format: "%02d:%02d", Int(camera.recordingTime) / 60, Int(camera.recordingTime) % 60))
                .font(.system(size: 13, weight: .semibold, design: .monospaced))
                .foregroundStyle(.white)
        }
        .padding(.horizontal, 10).padding(.vertical, 5)
        .background(.black.opacity(0.6), in: Capsule())
    }

    // MARK: 底部快门 + 模式条

    private var bottomBar: some View {
        VStack(spacing: 14) {
            HStack {
                // 最近媒体缩略图
                if let last = store.items(kind: nil, filter: .encryptedPhotos).first,
                   let img = VaultStore.shared.thumbnail(for: last) {
                    Image(uiImage: img).resizable().frame(width: 44, height: 44)
                        .clipShape(RoundedRectangle(cornerRadius: 8))
                } else {
                    RoundedRectangle(cornerRadius: 8).fill(.white.opacity(0.15)).frame(width: 44, height: 44)
                }
                Spacer()
                shutter
                Spacer()
                Button { AppRoute.shared.tab = .home } label: {
                    Image(systemName: "square.grid.2x2").font(.system(size: 20)).foregroundStyle(.white)
                }
            }
            .padding(.horizontal, 28)

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 10) {
                    ForEach(modes, id: \.self) { mode in
                        Button {
                            if mode == .disguise { DisguiseRouter.open(.calculator) }
                            else if mode == .blackPhoto || mode == .blackVideo {
                                camera.setMode(mode); showBlackScreen = true
                            } else { camera.setMode(mode) }
                        } label: {
                            Text(mode.shortTitle)
                                .font(.system(size: 12, weight: .medium))
                                .foregroundStyle(camera.currentMode == mode ? .black : .white)
                                .padding(.horizontal, 12).padding(.vertical, 6)
                                .background(camera.currentMode == mode ? .white : .white.opacity(0.18),
                                            in: Capsule())
                        }
                        .buttonStyle(.plain)
                    }
                    Button { showModeSheet = true } label: {
                        Image(systemName: "ellipsis").foregroundStyle(.white).font(.system(size: 14))
                            .frame(width: 32, height: 28)
                            .background(.white.opacity(0.18), in: Capsule())
                    }
                }
                .padding(.horizontal, 20)
            }
        }
        .padding(.bottom, 12)
    }

    private var shutter: some View {
        Button {
            if camera.isRecording { camera.stopRecording() }
            else if camera.currentMode.isVideo { camera.startRecording() }
            else { camera.capturePhoto() }
        } label: {
            ZStack {
                Circle().stroke(.white, lineWidth: 4).frame(width: 74, height: 74)
                Circle()
                    .foregroundStyle(camera.currentMode.isVideo ? .red : .white)
                    .frame(width: camera.isRecording ? 30 : 60, height: camera.isRecording ? 30 : 60)
                    .animation(.easeInOut(duration: 0.15), value: camera.isRecording)
            }
        }
    }
}

/// 拍摄模式（与 CameraViewModel 共用；小肥鱼如已有同名枚举以其为准）。
enum CameraMode: Hashable {
    case photoNormal, videoNormal, photoEncrypted, videoEncrypted
    case selfieVideoNormal, selfieVideoEncrypted, selfieBurst, burst
    case slowMotion120, slowMotion240
    case blackPhoto, blackVideo, disguise

    var isVideo: Bool {
        switch self {
        case .videoNormal, .videoEncrypted, .selfieVideoNormal, .selfieVideoEncrypted,
             .slowMotion120, .slowMotion240, .blackVideo: return true
        default: return false
        }
    }

    var shortTitle: String {
        switch self {
        case .photoNormal: return "普通拍照"
        case .videoNormal: return "普通录像"
        case .photoEncrypted: return "加密拍照"
        case .videoEncrypted: return "加密录像"
        case .selfieVideoNormal: return "自拍普通录像"
        case .selfieVideoEncrypted: return "自拍加密录像"
        case .selfieBurst, .burst: return "照片连拍"
        case .slowMotion120: return "120fps 慢动作"
        case .slowMotion240: return "240fps 慢动作"
        case .blackPhoto: return "黑屏拍照"
        case .blackVideo: return "黑屏录像"
        case .disguise: return "场景相机"
        }
    }
}