import SwiftUI

@main
struct FovenraApp: App {
    @StateObject private var store = AppStore()

    init() {
        Images.warmUp()   // 图片缓存调大，第二次打开不再走网络
    }

    var body: some Scene {
        WindowGroup {
            HomeView()
                .environmentObject(store)
                .preferredColorScheme(.light)
                .tint(Theme.blue)
        }
    }
}
