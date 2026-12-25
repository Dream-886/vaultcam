import SwiftUI

@main
struct VaultCamApp: App {
    @StateObject private var lockManager = AppLockManager()
    @StateObject private var camera = CameraViewModel()
    @StateObject private var vault = VaultStore.shared
    @StateObject private var appRoute = AppRoute.shared
    @StateObject private var disguiseRouter = DisguiseRouter.shared
    @Environment(\.scenePhase) private var scenePhase

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(lockManager)
                .environmentObject(camera)
                .environmentObject(vault)
                .environmentObject(appRoute)
                .environmentObject(disguiseRouter)
                .onChange(of: scenePhase) { _, phase in
                    switch phase {
                    case .background, .inactive:
                        lockManager.sceneDidEnterBackground()
                        camera.handleBackground()
                    case .active:
                        lockManager.sceneDidBecomeActive()
                        camera.handleForeground()
                    @unknown default:
                        break
                    }
                }
        }
    }
}

struct RootView: View {
    @EnvironmentObject private var lockManager: AppLockManager
    @EnvironmentObject private var appRoute: AppRoute
    @EnvironmentObject private var disguiseRouter: DisguiseRouter

    var body: some View {
        Group {
            if !lockManager.isUnlocked {
                UnlockView()
            } else if lockManager.isDecoy {
                DecoyGalleryView()
            } else {
                routedView
            }
        }
        .preferredColorScheme(.light)
    }

    @ViewBuilder
    private var routedView: some View {
        if disguiseRouter.scene != nil {
            DisguiseContainer()
        } else {
            routedTabView
        }
    }

    @ViewBuilder
    private var routedTabView: some View {
        switch appRoute.tab {
        case .home:
            HomeView()
        case .camera:
            CameraView()
        case .gallery:
            NavigationStack { GalleryView() }
        case .settings:
            NavigationStack { SettingsView() }
        }
    }
}

private struct DecoyGalleryView: View {
    @EnvironmentObject private var lockManager: AppLockManager
    var body: some View {
        NavigationStack {
            ContentUnavailableView("没有照片", systemImage: "photo.on.rectangle", description: Text("示例空相册"))
                .navigationTitle("照片")
                .toolbar { ToolbarItem(placement: .topBarTrailing) { Button("锁定") { lockManager.lock() } } }
        }
    }
}
