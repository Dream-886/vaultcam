import SwiftUI
import Combine

/// 伪装场景 2：假锁屏（时间、日期、通知条）。上滑或长按底部指示条触发拍摄。
struct LockScreenView: View {
    @EnvironmentObject private var camera: CameraViewModel
    @State private var now = Date()
    @State private var dragOffset: CGFloat = 0

    private var timeString: String {
        let f = DateFormatter(); f.dateFormat = "HH:mm"
        return f.string(from: now)
    }
    private var dateString: String {
        let f = DateFormatter(); f.dateFormat = "M月d日 EEEE"
        return f.string(from: now)
    }

    var body: some View {
        ZStack {
            // 假壁纸：渐变 + 圆点
            LinearGradient(colors: [Color(red: 0.15, green: 0.18, blue: 0.4),
                                    Color(red: 0.45, green: 0.25, blue: 0.55)],
                           startPoint: .top, endPoint: .bottom)
                .ignoresSafeArea()

            VStack {
                Spacer()
                Text(dateString)
                    .font(.system(size: 18, weight: .medium))
                    .foregroundStyle(.white.opacity(0.9))
                Text(timeString)
                    .font(.system(size: 84, weight: .thin))
                    .foregroundStyle(.white)
                    .monospacedDigit()
                Spacer()

                // 假通知条
                VStack(spacing: 8) {
                    fakeNotice("微信", "【文件传输助手】收到一张图片")
                    fakeNotice("日历", "明天 09:30 产品评审会")
                }
                .padding(.horizontal, 12)

                // 底部假指示条（上滑触发）
                Capsule()
                    .fill(.white.opacity(0.6))
                    .frame(width: 130, height: 5)
                    .padding(.bottom, 10)
                    .offset(y: dragOffset)
            }
        }
        .onReceive(Timer.publish(every: 1, on: .main, in: .common).autoconnect()) { now = $0 }
        .contentShape(Rectangle())
        .gesture(
            DragGesture()
                .onChanged { dragOffset = min(0, $0.translation.height) }
                .onEnded { value in
                    dragOffset = 0
                    if value.translation.height < -60 { camera.capturePhoto() }   // 上滑拍照
                }
        )
        .onLongPressGesture(minimumDuration: 0.6) {
            if !camera.isRecording { camera.startRecording() }
        } onPressingChanged: { pressing in
            if !pressing && camera.isRecording { camera.stopRecording() }
        }
    }

    private func fakeNotice(_ app: String, _ text: String) -> some View {
        HStack(spacing: 10) {
            RoundedRectangle(cornerRadius: 8).fill(.white.opacity(0.85)).frame(width: 34, height: 34)
                .overlay(Image(systemName: "message.fill").foregroundStyle(.gray).font(.system(size: 15)))
            VStack(alignment: .leading, spacing: 2) {
                Text(app).font(.system(size: 13, weight: .semibold)).foregroundStyle(.white.opacity(0.9))
                Text(text).font(.system(size: 13)).foregroundStyle(.white.opacity(0.75)).lineLimit(1)
            }
            Spacer()
        }
        .padding(10)
        .background(.white.opacity(0.14), in: RoundedRectangle(cornerRadius: 16))
    }
}