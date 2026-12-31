import SwiftUI

/// 远端图床。所有人物贴图都从主站拿，App 里不打包图片。
///
/// 好处：换衣服、加姿势、改形象，只要把新 png 传到
/// https://www.jiapainb678.xyz/assets/ 下，改一下名字映射，
/// 手机上打开就是新的 —— 不用重新签名安装。
enum Images {
    static let base = "https://www.jiapainb678.xyz/assets/"

    static func url(_ name: String) -> URL? {
        name.hasPrefix("http") ? URL(string: name) : URL(string: base + name + ".png")
    }

    /// 起 App 时把缓存调大，第二次打开基本不再走网络
    static func warmUp() {
        URLCache.shared = URLCache(
            memoryCapacity: 64 * 1024 * 1024,
            diskCapacity: 512 * 1024 * 1024,
            diskPath: "fovenra-images"
        )
    }
}

struct RemoteImage: View {
    let name: String
    var contentMode: ContentMode = .fit

    @State private var failed = false

    var body: some View {
        AsyncImage(url: Images.url(name), transaction: .init(animation: .easeOut(duration: 0.18))) { phase in
            switch phase {
            case .success(let img):
                img.resizable().aspectRatio(contentMode: contentMode)
            case .failure:
                placeholder.opacity(0.6)
            case .empty:
                placeholder
            @unknown default:
                placeholder
            }
        }
    }

    private var placeholder: some View {
        ZStack {
            Circle().fill(Color(hex: 0xEDF3FF))
            Image(systemName: "person.fill")
                .font(.system(size: 22))
                .foregroundColor(Color(hex: 0xB7C9E6))
        }
    }
}
