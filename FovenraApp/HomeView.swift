import SwiftUI

struct HomeView: View {
    @EnvironmentObject var store: AppStore
    @State private var draft: String = ""
    @State private var scrollY: CGFloat = 0
    @State private var showDrawer = false
    @State private var showProfile = false

    private let orbSize: CGFloat = 136
    private let minScale: CGFloat = 0.63
    private let headroom: CGFloat = 214      // 圆窗占位

    // 由滚动位置算缩放（1:1 用设计稿那条曲线）
    private var scale: CGFloat {
        let t = min(1, max(0, scrollY / 200))
        let e = 1 - pow(1 - t, 2.6)
        return 1 - (1 - minScale) * e
    }
    private var whoOpacity: Double {
        let t = min(1, max(0, scrollY / 200))
        return Double(max(0, min(1, 1 - max(0, t - 0.12) * 2.2)))
    }
    private var bandOpacity: Double {
        let t = min(1, max(0, scrollY / 200))
        return Double(min(1, t * 1.8))
    }

    var body: some View {
        ZStack(alignment: .top) {
            Theme.background

            // 圆窗后面的那层底衬，滚动时浮出来，挡住从人头下穿过的内容
            LinearGradient(
                stops: [
                    .init(color: Theme.bg, location: 0),
                    .init(color: Theme.bg, location: 0.72),
                    .init(color: Theme.bg.opacity(0), location: 1)
                ],
                startPoint: .top, endPoint: .bottom
            )
            .frame(height: 210)
            .opacity(bandOpacity)
            .allowsHitTesting(false)

            VStack(spacing: 0) {
                scroll
                composer
            }

            topButtons
            orbLayer
        }
        .sheet(isPresented: $showDrawer) {
            DrawerView().environmentObject(store)
        }
        .fullScreenCover(isPresented: $showProfile) {
            ProfileView().environmentObject(store)
        }
    }

    // MARK: 顶部两个按钮
    private var topButtons: some View {
        HStack {
            DotButton { showDrawer = true }
            Spacer()
            LogoButton { store.clearChat() }
        }
        .padding(.horizontal, 18)
        .padding(.top, 12)
        .zIndex(40)
    }

    // MARK: 圆窗 + 名字
    private var orbLayer: some View {
        VStack(spacing: 0) {
            Button { showProfile = true } label: {
                OrbView(imageName: store.outfit.workImage)
                    .frame(width: orbSize, height: orbSize)
                    .scaleEffect(scale, anchor: .center)
            }
            .buttonStyle(.plain)

            VStack(spacing: 3) {
                HStack(spacing: 6) {
                    Circle().fill(Theme.ok).frame(width: 7, height: 7)
                        .overlay(Circle().stroke(Theme.ok.opacity(0.18), lineWidth: 4))
                    Text(store.displayName)
                        .font(.system(size: 15, weight: .bold))
                        .foregroundColor(Theme.ink)
                }
                Text(store.statusLine)
                    .font(.system(size: 11.5))
                    .foregroundColor(Theme.ink3)
            }
            .padding(.top, 8)
            .opacity(whoOpacity)
            .offset(y: -(orbSize * (1 - scale)) * 0.5)
        }
        .padding(.top, 14)
        .allowsHitTesting(true)
        .zIndex(35)
        .animation(.easeOut(duration: 0.12), value: scrollY)
    }

    // MARK: 消息区
    private var scroll: some View {
        ScrollViewReader { proxy in
            ScrollView(.vertical, showsIndicators: false) {
                VStack(spacing: 0) {
                    Color.clear.frame(height: headroom)     // 给圆窗让位
                    LazyVStack(spacing: 14) {
                        ForEach(store.messages) { m in
                            MessageRow(message: m, name: store.displayName)
                                .id(m.id)
                        }
                        if let e = store.errorLine {
                            Text(e)
                                .font(.system(size: 12.5))
                                .foregroundColor(Color(hex: 0xCF4141))
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .padding(.horizontal, 30)
                        }
                        Color.clear.frame(height: 1).id("BOTTOM")
                    }
                    .padding(.horizontal, 18)
                    .padding(.bottom, 20)
                }
                .background(
                    GeometryReader { geo in
                        Color.clear.preference(
                            key: ScrollOffsetKey.self,
                            value: -geo.frame(in: .named("scrollArea")).minY
                        )
                    }
                )
            }
            .coordinateSpace(name: "scrollArea")
            .onPreferenceChange(ScrollOffsetKey.self) { v in
                scrollY = max(0, v)
            }
            .onChange(of: store.messages.count) { _ in
                withAnimation(.easeOut(duration: 0.25)) { proxy.scrollTo("BOTTOM", anchor: .bottom) }
            }
        }
    }

    // MARK: 底部输入条
    private var composer: some View {
        VStack(spacing: 6) {
            HStack(alignment: .bottom, spacing: 10) {
                TextField(store.config.welcomePlaceholder, text: $draft, axis: .vertical)
                    .lineLimit(1...4)
                    .font(.system(size: 15))
                    .foregroundColor(Theme.ink)
                    .padding(.leading, 4)

                Button {
                    // 加号：预留给附件，v1 先不做
                } label: {
                    Image(systemName: "plus")
                        .font(.system(size: 17, weight: .medium))
                        .foregroundColor(Theme.ink3)
                        .frame(width: 30, height: 30)
                }
                .buttonStyle(.plain)

                Button {
                    let t = draft
                    draft = ""
                    store.send(t)
                } label: {
                    ZStack {
                        Circle()
                            .fill(store.sending ? Theme.ink3 : Theme.blue)
                            .shadow(color: Theme.blue.opacity(0.35), radius: 9, x: 0, y: 4)
                        Image(systemName: store.sending ? "stop.fill" : "arrow.up")
                            .font(.system(size: 16, weight: .bold))
                            .foregroundColor(.white)
                    }
                    .frame(width: 38, height: 38)
                }
                .buttonStyle(.plain)
                .disabled(draft.trimmingCharacters(in: .whitespaces).isEmpty && !store.sending)
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 8)
            .background(
                Capsule(style: .continuous)
                    .fill(.white)
                    .overlay(Capsule().stroke(Theme.line, lineWidth: 1))
                    .shadow(color: Theme.blue.opacity(0.10), radius: 16, x: 0, y: 8)
            )

            Text("AI 生成的内容可能存在错误，请核对重要信息。对话保存在当前设备。")
                .font(.system(size: 10.5))
                .foregroundColor(Theme.ink3)
                .padding(.bottom, 2)
        }
        .padding(.horizontal, 16)
        .padding(.top, 10)
        .padding(.bottom, 10)
        .background(
            LinearGradient(
                stops: [
                    .init(color: Theme.bg.opacity(0), location: 0),
                    .init(color: Theme.bg, location: 0.45),
                    .init(color: Theme.bg, location: 1)
                ],
                startPoint: .top, endPoint: .bottom
            )
        )
    }
}

// MARK: - 圆窗
struct OrbView: View {
    var imageName: String
    @State private var breathe = false

    var body: some View {
        ZStack {
            Circle()
                .fill(
                    RadialGradient(
                        colors: [.white, Color(hex: 0xE9F1FF)],
                        center: UnitPoint(x: 0.5, y: 0.24),
                        startRadius: 2, endRadius: 120
                    )
                )
            RemoteImage(name: imageName, contentMode: .fill)
                .frame(width: 138, height: 138)
                .offset(y: breathe ? -1.6 : 1.6)
                .animation(.easeInOut(duration: 3.2).repeatForever(autoreverses: true), value: breathe)
        }
        .frame(width: 136, height: 136)
        .clipShape(Circle())
        .overlay(Circle().stroke(Theme.blue.opacity(0.14), lineWidth: 1))
        .shadow(color: Theme.blue.opacity(0.28), radius: 17, x: 0, y: 8)
        .onAppear { breathe = true }
    }
}

// MARK: - 消息行
struct MessageRow: View {
    var message: ChatMessage
    var name: String

    private var isMe: Bool { message.role == .me }

    var body: some View {
        HStack(alignment: .top, spacing: 9) {
            if !isMe { avatar }
            if isMe { Spacer(minLength: 40) }

            VStack(alignment: isMe ? .trailing : .leading, spacing: 4) {
                if let sec = message.voiceSeconds {
                    voiceBubble(seconds: sec)
                } else {
                    Text(message.text.isEmpty ? "…" : message.text)
                        .font(.system(size: 14.5))
                        .lineSpacing(5)
                        .foregroundColor(isMe ? .white : Theme.ink2)
                        .padding(.horizontal, 15)
                        .padding(.vertical, 12)
                        .background(
                            Group {
                                if isMe {
                                    LinearGradient(colors: [Theme.blue, Theme.blueDeep],
                                                   startPoint: .topLeading, endPoint: .bottomTrailing)
                                } else {
                                    LinearGradient(colors: [.white, .white],
                                                   startPoint: .top, endPoint: .bottom)
                                }
                            }
                        )
                        .clipShape(
                            UnevenRoundedRectangle(
                                topLeadingRadius: 18,
                                bottomLeadingRadius: isMe ? 18 : 6,
                                bottomTrailingRadius: isMe ? 6 : 18,
                                topTrailingRadius: 18,
                                style: .continuous
                            )
                        )
                        .overlay(
                            UnevenRoundedRectangle(
                                topLeadingRadius: 18,
                                bottomLeadingRadius: isMe ? 18 : 6,
                                bottomTrailingRadius: isMe ? 6 : 18,
                                topTrailingRadius: 18,
                                style: .continuous
                            )
                            .stroke(isMe ? .clear : Theme.line, lineWidth: 1)
                        )
                        .shadow(color: isMe ? Theme.blue.opacity(0.22) : Theme.shadow(), radius: 10, x: 0, y: 5)
                }

                if !message.streaming {
                    Text(message.date.formatted(date: .omitted, time: .shortened))
                        .font(.system(size: 10.5))
                        .foregroundColor(Theme.ink3)
                }
            }

            if !isMe { Spacer(minLength: 40) }
        }
    }

    private var avatar: some View {
        ZStack {
            Circle().fill(
                LinearGradient(colors: [Color(hex: 0x4E83F2), Theme.blue],
                               startPoint: .topLeading, endPoint: .bottomTrailing)
            )
            Text(String(name.prefix(1)))
                .font(.system(size: 13, weight: .bold))
                .foregroundColor(.white)
        }
        .frame(width: 32, height: 32)
    }

    private func voiceBubble(seconds: Int) -> some View {
        HStack(spacing: 8) {
            Image(systemName: "waveform")
                .font(.system(size: 17))
                .foregroundColor(Theme.blue)
            Text(String(format: "0:%02d", seconds))
                .font(.system(size: 13))
                .foregroundColor(Theme.ink2)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .cardStyle(radius: 16)
    }
}

struct ScrollOffsetKey: PreferenceKey {
    static var defaultValue: CGFloat = 0
    static func reduce(value: inout CGFloat, nextValue: () -> CGFloat) {
        value = nextValue()
    }
}
