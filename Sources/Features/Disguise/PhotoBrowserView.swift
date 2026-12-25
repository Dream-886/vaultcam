import SwiftUI

/// 伪装场景 4：假图片浏览（看起来像在看相册/图片，实为拍摄伪装）。
/// 左右滑动切换假图；长按任意位置触发录像。
struct PhotoBrowserView: View {
    @EnvironmentObject private var camera: CameraViewModel
    @State private var index = 0

    // 用系统渐变色块当「示例图片」，避免引入外部素材
    private let pages: [(Color, Color, String)] = [
        (Color(red: 0.95, green: 0.75, blue: 0.6), Color(red: 0.9, green: 0.45, blue: 0.5), "日落海滩"),
        (Color(red: 0.55, green: 0.8, blue: 0.9), Color(red: 0.3, green: 0.55, blue: 0.85), "山间湖泊"),
        (Color(red: 0.7, green: 0.85, blue: 0.6), Color(red: 0.35, green: 0.6, blue: 0.4), "森林小径"),
    ]

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()

            VStack(spacing: 0) {
                HStack {
                    Text("\(index + 1) / \(pages.count)")
                        .font(.system(size: 13)).foregroundStyle(.white.opacity(0.7))
                    Spacer()
                    Image(systemName: "square.and.arrow.up").foregroundStyle(.white.opacity(0.7))
                }
                .padding(.horizontal, 16).padding(.top, 8)

                Spacer()

                LinearGradient(colors: [pages[index].0, pages[index].1],
                               startPoint: .topLeading, endPoint: .bottomTrailing)
                    .frame(height: 420)
                    .clipShape(RoundedRectangle(cornerRadius: 14))
                    .overlay(Text(pages[index].2)
                        .font(.system(size: 15)).foregroundStyle(.white.opacity(0.85)))
                    .padding(.horizontal, 20)

                Spacer()

                HStack(spacing: 8) {
                    ForEach(0..<pages.count, id: \.self) { i in
                        Circle()
                            .fill(i == index ? .white : .white.opacity(0.3))
                            .frame(width: 7, height: 7)
                    }
                }
                .padding(.bottom, 24)
            }
        }
        .gesture(
            DragGesture()
                .onEnded { value in
                    let t = value.translation.width
                    if t < -50 { index = (index + 1) % pages.count }
                    else if t > 50 { index = (index - 1 + pages.count) % pages.count }
                }
        )
        .onLongPressGesture(minimumDuration: 0.5) {
            if !camera.isRecording { camera.startRecording() }
        } onPressingChanged: { pressing in
            if !pressing && camera.isRecording { camera.stopRecording() }
        }
    }
}