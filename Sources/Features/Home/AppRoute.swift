import SwiftUI

/// 全局底部 Tab 路由（首页/相机/相册/设置）。
final class AppRoute: ObservableObject {
    static let shared = AppRoute()
    enum Tab: String { case home, camera, gallery, settings }
    @Published var tab: Tab = .home
}

/// 相册入口路由：从首页/相机页跳到指定筛选的相册。
public enum GalleryTab: Hashable { case encryptedPhotos, encryptedVideos, videos, trash, favorites }

enum GalleryRouter {
    static var target: GalleryTab?
    static func open(_ tab: GalleryTab) {
        target = tab
        AppRoute.shared.tab = .gallery
    }
}

/// 伪装场景路由：打开某个伪装场景视图（覆盖全屏）。
enum DisguiseScene: Hashable { case calculator, lockScreen, browser, photoBrowser, puzzle, payment, notes, video }

final class DisguiseRouter: ObservableObject {
    static let shared = DisguiseRouter()
    @Published var scene: DisguiseScene?
    static func open(_ s: DisguiseScene) { shared.scene = s }
    static func close() { shared.scene = nil }
}