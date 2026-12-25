import SwiftUI

/// 伪装场景容器：覆盖全屏展示某个伪装场景；切后台/收到隐藏手势时调用相机拍照或录像，
/// 录完自动回到伪装界面，全程不显示相机界面。
struct DisguiseContainer: View {
    @EnvironmentObject private var camera: CameraViewModel
    @StateObject private var router = DisguiseRouter.shared
    @AppStorage("vc.gestureType") private var gestureType = 0
    @AppStorage("vc.showGestureHint") private var showGestureHint = true

    var body: some View {
        ZStack {
            switch router.scene {
            case .some(.calculator): CalculatorView()
            case .some(.lockScreen): LockScreenView()
            case .some(.browser): BrowserView()
            case .some(.photoBrowser): PhotoBrowserView()
            case .some(.puzzle): PuzzleView()
            case .some(.payment): PaymentCodeView()
            case .some(.notes): NotesView()
            case .some(.video): BrowserView()   // 视频场景暂用浏览器占位
            case .none: EmptyView()
            }

            // 隐藏手势热区：角落热区模式时右下角透明小区域
            if gestureType == 3 {
                CornerHotZone()
            }

            // 极小的隐藏触发提示（可在设置中关闭）
            if showGestureHint, let scene = router.scene, scene != .lockScreen {
                VStack {
                    Spacer()
                    HStack {
                        Spacer()
                        Text(gestureHintText)
                            .font(.system(size: 9))
                            .foregroundStyle(.black.opacity(0.18))
                            .padding(.trailing, 6).padding(.bottom, 4)
                    }
                }
                .allowsHitTesting(false)
            }
        }
        .statusBarHidden(router.scene == .lockScreen)
    }

    private var gestureHintText: String {
        switch gestureType {
        case 1: return "长按触发"
        case 2: return "音量键"
        case 3: return "角落"
        default: return "双击触发"
        }
    }

    /// 角落热区：右下角 64×64 透明按钮，隐藏手势模式 3 的触发入口。
    private struct CornerHotZone: View {
        @EnvironmentObject private var camera: CameraViewModel
        var body: some View {
            VStack {
                Spacer()
                HStack {
                    Spacer()
                    Color.clear.frame(width: 64, height: 64)
                        .contentShape(Rectangle())
                        .onTapGesture(count: 2) { camera.capturePhoto() }
                        .onLongPressGesture(minimumDuration: 0.4) {
                            if !camera.isRecording { camera.startRecording() }
                        } onPressingChanged: { pressing in
                            if !pressing && camera.isRecording { camera.stopRecording() }
                        }
                }
            }
            .ignoresSafeArea()
        }
    }
}