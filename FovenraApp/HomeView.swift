import SwiftUI
import UIKit

struct HomeView: View {
    @EnvironmentObject var store: AppStore
    @State private var draft: String = ""
    @State private var scrollY: CGFloat = 0
    @State private var showDrawer = false
    @State private var showProfile = false
    @State private var showTools = false
    @State private var contentH: CGFloat = 0
    @State private var stick: Bool = true

    private let orbSize: CGFloat = 136
    private let minScale: CGFloat = 0.63
    private let headroom: CGFloat = 214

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
        .sheet(isPresented: $showTools) {
            ToolsPanel().environmentObject(store)
        }
    }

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
        GeometryReader { outer in
            ScrollViewReader { proxy in
                ScrollView(.vertical, showsIndicators: false) {
                    VStack(spacing: 0) {
                        Color.clear.frame(height: headroom)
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
                            Color.clear.preference(key: ScrollOffsetKey.self,
                                                   value: -geo.frame(in: .named("scrollArea")).minY)
                        }
                    )
                    .background(
                        GeometryReader { g in
                            Color.clear.preference(key: ContentHeightKey.self, value: g.size.height)
                        }
                    )
                }
                .coordinateSpace(name: "scrollArea")
                .scrollDismissesKeyboard(.interactively)
                .simultaneousGesture(TapGesture().onEnded { hideKeyboard() })
                .onPreferenceChange(ScrollOffsetKey.self) { v in
                    let y = max(0, v)
                    scrollY = y
                    if contentH > 0 {
                        stick = (y + outer.size.height + 96) >= contentH
                    }
                }
                .onPreferenceChange(ContentHeightKey.self) { v in
                    contentH = v
                }
                .onChange(of: store.messages.count) { _ in
                    stick = true
                    withAnimation(.easeOut(duration: 0.25)) { proxy.scrollTo("BOTTOM", anchor: .bottom) }
                }
                .onChange(of: store.messages.last?.text) { _ in
                    if stick { proxy.scrollTo("BOTTOM", anchor: .bottom) }
                }
                .overlay(alignment: .bottom) {
                    if !stick {
                        Button {
                            stick = true
                            withAnimation(.easeOut(duration: 0.28)) { proxy.scrollTo("BOTTOM", anchor: .bottom) }
                        } label: {
                            Image(systemName: "arrow.down")
                                .font(.system(size: 15, weight: .semibold))
                                .foregroundColor(Theme.blue)
                                .frame(width: 36, height: 36)
                                .background(Circle().fill(.white))
                                .overlay(Circle().stroke(Theme.blueLine, lineWidth: 1))
                                .shadow(color: Color(hex: 0x2E6BE6).opacity(0.20), radius: 10, x: 0, y: 5)
                        }
                        .buttonStyle(.plain)
                        .padding(.bottom, 12)
                        .transition(.opacity)
                    }
                }
            }
        }
    }

    // MARK: 底部输入条
    private var composer: some View {
        VStack(spacing: 6) {
            HStack(alignment: .bottom, spacing: 10) {
                TextField(store.config.welcomePlaceholder, text: $draft, axis: .vertical)
                    .lineLimit(1...4)
                    .font(.system(size: 17))
                    .foregroundColor(Theme.ink)
                    .padding(.leading, 4)

                Button {
                    showTools = true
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
                .font(.system(size: 11))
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

    @State private var revealed: Int = 0

    private var isMe: Bool { message.role == .me }
    private var full: String { message.text }

    var body: some View {
        HStack(alignment: .top, spacing: 9) {
            if !isMe { avatar }
            if isMe { Spacer(minLength: 40) }

            VStack(alignment: isMe ? .trailing : .leading, spacing: 4) {
                if let sec = message.voiceSeconds {
                    voiceBubble(seconds: sec)
                } else if !isMe && message.streaming && full.isEmpty {
                    TypingDots()
                } else {
                    bubble
                }

                if !message.streaming {
                    Text(message.date.formatted(date: .omitted, time: .shortened))
                        .font(.system(size: 11))
                        .foregroundColor(Theme.ink3)
                }
            }

            if !isMe { Spacer(minLength: 40) }
        }
        .task(id: full) {
            if isMe {
                revealed = full.count
                return
            }
            while revealed < full.count {
                if Task.isCancelled { return }
                let remain = full.count - revealed
                let step = max(1, remain / 6)
                revealed = min(full.count, revealed + step)
                try? await Task.sleep(nanoseconds: 16000000)
            }
        }
    }

    private var shown: String {
        if isMe { return full.isEmpty ? "…" : full }
        if revealed >= full.count { return full.isEmpty ? "…" : full }
        return String(full.prefix(max(1, revealed)))
    }

    private var bubble: some View {
        Text(shown)
            .font(.system(size: 17))
            .lineSpacing(7)
            .foregroundColor(isMe ? .white : Theme.ink2)
            .padding(.horizontal, 15)
            .padding(.vertical, 12)
            .background(
                ZStack {
                    if isMe {
                        LinearGradient(colors: [Theme.blue, Theme.blueDeep],
                                       startPoint: .topLeading, endPoint: .bottomTrailing)
                    } else {
                        Rectangle().fill(.ultraThinMaterial)
                        LinearGradient(colors: [
                            Color.white.opacity(0.60),
                            Color.white.opacity(0.24),
                            Color(hex: 0xDCE7FB).opacity(0.20)
                        ], startPoint: .topLeading, endPoint: .bottomTrailing)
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
                .stroke(
                    LinearGradient(colors: isMe
                                   ? [Color.white.opacity(0.42), Color.clear, Color.black.opacity(0.10)]
                                   : [Color.white.opacity(0.95), Color.white.opacity(0.32), Theme.line.opacity(0.55)],
                                   startPoint: .topLeading, endPoint: .bottomTrailing),
                    lineWidth: 1
                )
            )
            .shadow(color: isMe ? Color(hex: 0x1B4FC4).opacity(0.22) : Color(hex: 0x2E6BE6).opacity(0.07),
                    radius: 12, x: 0, y: 6)
            .shadow(color: isMe ? Color.clear : Color.white.opacity(0.55), radius: 2, x: 0, y: -1)
    }

    private var avatar: some View {
        ZStack {
            Circle().fill(Color(hex: 0xE9F1FF))
            RemoteImage(name: "ava_wave_bust", contentMode: .fill)
                .frame(width: 34, height: 34)
        }
        .frame(width: 34, height: 34)
        .clipShape(Circle())
        .overlay(Circle().stroke(Color.white.opacity(0.92), lineWidth: 1))
        .shadow(color: Color(hex: 0x2E6BE6).opacity(0.14), radius: 6, x: 0, y: 3)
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

// MARK: - 等待时的三个点
struct TypingDots: View {
    @State private var go = false

    var body: some View {
        HStack(spacing: 5) {
            ForEach(0..<3, id: \.self) { i in
                Circle()
                    .fill(Theme.ink3.opacity(0.78))
                    .frame(width: 7, height: 7)
                    .offset(y: go ? -5 : 0)
                    .animation(
                        .easeInOut(duration: 0.42)
                        .repeatForever(autoreverses: true)
                        .delay(Double(i) * 0.14),
                        value: go
                    )
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 15)
        .background(
            ZStack {
                Rectangle().fill(.ultraThinMaterial)
                LinearGradient(colors: [Color.white.opacity(0.60), Color.white.opacity(0.22)],
                               startPoint: .topLeading, endPoint: .bottomTrailing)
            }
        )
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .stroke(Color.white.opacity(0.92), lineWidth: 1)
        )
        .onAppear { go = true }
    }
}

struct ScrollOffsetKey: PreferenceKey {
    static var defaultValue: CGFloat = 0
    static func reduce(value: inout CGFloat, nextValue: () -> CGFloat) {
        value = nextValue()
    }
}

struct ContentHeightKey: PreferenceKey {
    static var defaultValue: CGFloat = 0
    static func reduce(value: inout CGFloat, nextValue: () -> CGFloat) {
        value = max(value, nextValue())
    }
}

func hideKeyboard() {
    UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder),
                                    to: nil, from: nil, for: nil)
}
