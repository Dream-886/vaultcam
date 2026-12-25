import SwiftUI

/// 模式选择弹层（参考主人截图 2）：半透明圆角面板 + 取消。
struct ModeSheetView: View {
    let onSelect: (CameraMode) -> Void

    private let groups: [(String, [CameraMode])] = [
        ("自拍", [.selfieVideoEncrypted, .selfieVideoNormal, .selfieBurst]),
        ("常规", [.videoEncrypted, .videoNormal, .burst]),
        ("慢动作", [.slowMotion120, .slowMotion240]),
        ("隐蔽", [.blackPhoto, .blackVideo, .disguise]),
    ]

    var body: some View {
        VStack(spacing: 0) {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    ForEach(groups, id: \.0) { title, modes in
                        VStack(alignment: .leading, spacing: 8) {
                            Text(title)
                                .font(.system(size: 13, weight: .semibold))
                                .foregroundStyle(.secondary)
                            ForEach(modes, id: \.self) { mode in
                                Button { onSelect(mode) } label: {
                                    HStack {
                                        Text(mode.shortTitle)
                                            .font(.system(size: 17))
                                            .foregroundStyle(.primary)
                                        Spacer()
                                        Image(systemName: "chevron.right")
                                            .font(.system(size: 13))
                                            .foregroundStyle(.tertiary)
                                    }
                                    .padding(.vertical, 6)
                                }
                                .buttonStyle(.plain)
                                Divider().opacity(0.4)
                            }
                        }
                    }
                }
                .padding(20)
            }

            Button { onSelect(.photoNormal) } label: {
                Text("普通拍照（默认）").font(.system(size: 15))
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity).padding(.vertical, 12)
                    .background(.tint, in: RoundedRectangle(cornerRadius: 14))
            }
            .padding(.horizontal, 20).padding(.bottom, 8)
        }
        .presentationDragIndicator(.visible)
    }
}

/// 黑屏相机页：全黑界面 + 中央极暗提示 + 角落小停止控件。
/// 双击拍照、长按录像（音量键快门由 CameraViewModel 统一处理）。
struct BlackScreenCameraView: View {
    @EnvironmentObject private var camera: CameraViewModel
    @Environment(\.dismiss) private var dismiss
    @State private var hintVisible = true

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()

            if hintVisible {
                VStack(spacing: 14) {
                    Image(systemName: "moon.fill")
                        .font(.system(size: 30))
                        .foregroundStyle(.white.opacity(0.14))
                    Text("黑屏模式 · 双击拍照 / 长按录像")
                        .font(.system(size: 15))
                        .foregroundStyle(.white.opacity(0.16))
                }
            }

            // 角落极小停止控件（合规：保留可见的录制状态）
            if camera.isRecording {
                VStack {
                    HStack {
                        Spacer()
                        Button { camera.stopRecording() } label: {
                            Image(systemName: "stop.fill")
                                .font(.system(size: 12))
                                .foregroundStyle(.red.opacity(0.5))
                                .frame(width: 26, height: 26)
                                .background(.white.opacity(0.05), in: Circle())
                        }
                        .padding(.trailing, 10).padding(.top, 50)
                    }
                    Spacer()
                }
            }
        }
        .contentShape(Rectangle())
        .onTapGesture(count: 2) { camera.capturePhoto() }
        .onLongPressGesture(minimumDuration: 0.4) {
            if !camera.isRecording { camera.startRecording() }
        } onPressingChanged: { pressing in
            if !pressing && camera.isRecording { camera.stopRecording() }
        }
        .onAppear {
            DispatchQueue.main.asyncAfter(deadline: .now() + 2.5) { hintVisible = false }
        }
        .onChange(of: camera.blackScreenActive) { on in if !on { dismiss() } }
        .onDisappear { if camera.blackScreenActive { camera.exitBlackScreen() } }
    }
}