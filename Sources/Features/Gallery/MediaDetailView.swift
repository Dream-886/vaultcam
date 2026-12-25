import SwiftUI
import UIKit
import AVKit

/// 媒体详情：照片缩放浏览；视频用 AVPlayer 播放（临时解密文件，退出即清理）。
struct MediaDetailView: View {
    let item: VaultItem
    @Environment(\.dismiss) private var dismiss
    @State private var zoom: CGFloat = 1
    @State private var player: AVPlayer?
    @State private var tempURL: URL?
    @State private var fullImage: UIImage?

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            if item.kind == .video {
                VideoPlayerView(url: tempURL ?? URL(fileURLWithPath: "/dev/null"))
                    .ignoresSafeArea()
            } else if let img = fullImage ?? VaultStore.shared.thumbnail(for: item) {
                Image(uiImage: img)
                    .resizable().scaledToFit()
                    .scaleEffect(zoom)
                    .gesture(MagnifyGesture()
                        .onChanged { zoom = max(1, min(4, $0.magnification)) }
                        .onEnded { _ in if zoom < 1.1 { zoom = 1 } })
            } else {
                ProgressView().tint(.white)
            }
        }
        .toolbar {
            ToolbarItem(placement: .confirmationAction) {
                Button("完成") { dismiss() }
            }
            ToolbarItem(placement: .bottomBar) {
                HStack(spacing: 28) {
                    Button { VaultStore.shared.toggleFavorite(item.id) } label: {
                        Image(systemName: item.favorite ? "star.fill" : "star")
                    }
                    Button { share() } label: { Image(systemName: "square.and.arrow.up") }
                }
            }
        }
        .onAppear(perform: prepare)
        .onDisappear(perform: cleanup)
    }

    private func prepare() {
        // 视频：一次性解密到临时文件播放；照片：加载全尺寸图
        if item.kind == .video, let url = VaultStore.shared.exportURL(for: item) {
            tempURL = url
            let p = AVPlayer(url: url)
            p.play()
            player = p
        } else if item.kind == .photo, let url = VaultStore.shared.exportURL(for: item) {
            tempURL = url
            fullImage = UIImage(contentsOfFile: url.path)
        }
    }

    private func share() {
        guard let url = VaultStore.shared.exportURL(for: item) else { return }
        let av = UIActivityViewController(activityItems: [url], applicationActivities: nil)
        UIApplication.shared.connectedScenes
            .compactMap { ($0 as? UIWindowScene)?.keyWindow }.first?.rootViewController?
            .present(av, animated: true)
        // 分享由系统接管，这里不立即删；退出详情页时统一清理
    }

    private func cleanup() {
        player?.pause()
        player = nil
        if let t = tempURL { try? FileManager.default.removeItem(at: t) }
        tempURL = nil
    }
}

/// AVPlayer 封装：URL 变化时才重建播放器。
struct VideoPlayerView: UIViewControllerRepresentable {
    let url: URL

    final class Coordinator { var lastURL: URL? }

    func makeCoordinator() -> Coordinator { Coordinator() }

    func makeUIViewController(context: Context) -> AVPlayerViewController {
        let vc = AVPlayerViewController()
        vc.player = AVPlayer(url: url)
        vc.allowsPictureInPicturePlayback = false
        context.coordinator.lastURL = url
        vc.player?.play()
        return vc
    }

    func updateUIViewController(_ uiViewController: AVPlayerViewController, context: Context) {
        if context.coordinator.lastURL != url {
            context.coordinator.lastURL = url
            uiViewController.player = AVPlayer(url: url)
            uiViewController.player?.play()
        }
    }
}