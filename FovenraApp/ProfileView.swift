import SwiftUI

/// 它的档案：改名字 / 换衣服（牌堆） / 出声
struct ProfileView: View {
    @EnvironmentObject var store: AppStore
    @Environment(\.dismiss) private var dismiss

    @State private var dx: CGFloat = 0          // 跟手位移
    @State private var dragging = false
    @State private var glow = false             // 确认时蓝光流一下
    @State private var editName = false
    @State private var nameDraft = ""
    @State private var speaking = false

    private let cardW: CGFloat = 150
    private let cardH: CGFloat = 200

    var body: some View {
        ZStack {
            Theme.background

            VStack(spacing: 0) {
                header

                // 当前穿上的人
                ZStack {
                    Circle()
                        .fill(RadialGradient(colors: [.white, Color(hex: 0xE9F1FF)],
                                             center: UnitPoint(x: 0.5, y: 0.28),
                                             startRadius: 2, endRadius: 130))
                        .frame(width: 168, height: 168)
                        .overlay(Circle().stroke(Theme.blue.opacity(0.14), lineWidth: 1))
                        .shadow(color: Theme.blue.opacity(0.24), radius: 18, x: 0, y: 9)

                    RemoteImage(name: store.outfit.standImage, contentMode: .fill)
                        .frame(width: 168, height: 168)
                        .clipShape(Circle())
                }
                .padding(.top, 6)

                // 名字 + 状态
                VStack(spacing: 3) {
                    Text(store.displayName)
                        .font(.system(size: 19, weight: .bold))
                        .foregroundColor(Theme.ink)
                    Text("穿的是「\(store.outfit.name)」· \(store.outfit.desc)")
                        .font(.system(size: 11.5))
                        .foregroundColor(Theme.ink3)
                }
                .padding(.top, 10)

                Spacer(minLength: 8)

                deck
                    .frame(height: cardH + 46)

                Text(store.previewIndex == store.outfitIndex
                     ? "点卡片穿上 · 左右滑动翻"
                     : "点卡片穿上")
                    .font(.system(size: 11.5))
                    .foregroundColor(store.previewIndex == store.outfitIndex ? Theme.ink3 : Theme.blue)
                    .padding(.top, 6)

                Spacer(minLength: 10)

                HStack(spacing: 10) {
                    Button {
                        nameDraft = store.displayName
                        editName = true
                    } label: {
                        Label("改名字", systemImage: "pencil")
                            .font(.system(size: 14, weight: .medium))
                            .foregroundColor(Theme.ink2)
                            .frame(maxWidth: .infinity)
                            .frame(height: 46)
                            .background(
                                RoundedRectangle(cornerRadius: 14, style: .continuous)
                                    .fill(.white)
                                    .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous)
                                        .stroke(Theme.line, lineWidth: 1))
                            )
                    }
                    .buttonStyle(.plain)

                    Button {
                        speaking.toggle()
                    } label: {
                        Label(speaking ? "停一下" : "让它说句话", systemImage: speaking ? "speaker.slash" : "waveform")
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundColor(.white)
                            .frame(maxWidth: .infinity)
                            .frame(height: 46)
                            .background(
                                RoundedRectangle(cornerRadius: 14, style: .continuous)
                                    .fill(LinearGradient(colors: [Color(hex: 0x3D7BF0), Theme.blue],
                                                         startPoint: .top, endPoint: .bottom))
                            )
                    }
                    .buttonStyle(.plain)
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 18)
            }
        }
        .alert("给它改个名字", isPresented: $editName) {
            TextField("名字", text: $nameDraft)
            Button("取消", role: .cancel) {}
            Button("改好") {
                let t = nameDraft.trimmingCharacters(in: .whitespaces)
                if !t.isEmpty { store.displayName = t; store.save() }
            }
        }
    }

    private var header: some View {
        HStack {
            Button { dismiss() } label: {
                Image(systemName: "chevron.down")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundColor(Theme.ink2)
                    .frame(width: 38, height: 38)
                    .background(Circle().fill(.white).shadow(color: Theme.shadow(), radius: 8, y: 3))
            }
            .buttonStyle(.plain)
            Spacer()
            Text("它的档案")
                .font(.system(size: 15, weight: .semibold))
                .foregroundColor(Theme.ink)
            Spacer()
            Color.clear.frame(width: 38, height: 38)
        }
        .padding(.horizontal, 18)
        .padding(.top, 8)
    }

    // MARK: - 牌堆
    private var deck: some View {
        GeometryReader { geo in
            let w = geo.size.width
            ZStack {
                ForEach(visibleIndices(), id: \.self) { idx in
                    let d = idx - store.previewIndex      // 0 = 最上
                    cardView(for: idx, depth: d, geoWidth: w)
                }
            }
            .frame(width: w, height: geo.size.height)
            .contentShape(Rectangle())
            .gesture(
                DragGesture()
                    .onChanged { v in
                        dragging = true
                        dx = v.translation.width
                    }
                    .onEnded { v in
                        dragging = false
                        let moved = v.translation.width
                        let speed = v.predictedEndTranslation.width - moved
                        if moved < -58 || speed < -60 {
                            step(1)
                        } else if moved > 58 || speed > 60 {
                            step(-1)
                        }
                        withAnimation(.spring(response: 0.42, dampingFraction: 0.78)) {
                            dx = 0
                        }
                    }
            )
        }
        .padding(.horizontal, 20)
    }

    private func visibleIndices() -> [Int] {
        let n = Outfit.all.count
        return Array(0..<min(5, n)).map { (store.previewIndex + $0) % n }
    }

    @ViewBuilder
    private func cardView(for idx: Int, depth d: Int, geoWidth: CGFloat) -> some View {
        let outfit = Outfit.all[idx]
        let isTop = d == 0
        let follow = isTop ? dx : 0

        VStack(spacing: 0) {
            RemoteImage(name: outfit.standImage, contentMode: .fill)
                .frame(width: cardW - 20, height: cardH - 46)
                .clipped()

            VStack(spacing: 1) {
                Text(outfit.name)
                    .font(.system(size: 13.5, weight: .semibold))
                    .foregroundColor(Theme.ink)
                Text(outfit.desc)
                    .font(.system(size: 10.5))
                    .foregroundColor(Theme.ink3)
                    .lineLimit(1)
            }
            .padding(.vertical, 8)
        }
        .frame(width: cardW, height: cardH)
        .background(.white)
        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .stroke(
                    glow && isTop && idx == store.outfitIndex
                    ? AnyShapeStyle(LinearGradient(colors: [Theme.blue, Color(hex: 0x7FB0FF), Theme.blue],
                                                   startPoint: .topLeading, endPoint: .bottomTrailing))
                    : AnyShapeStyle(Color(hex: 0x1F4796).opacity(0.08)),
                    lineWidth: glow && isTop ? 2 : 1
                )
        )
        .shadow(color: Color(hex: 0x1F4796).opacity(0.18), radius: 13, x: 0, y: 9)
        .offset(x: CGFloat(d) * 13 + follow, y: CGFloat(d) * 16)
        .scaleEffect(1 - CGFloat(d) * 0.025, anchor: .center)
        .rotationEffect(.degrees(Double(d) * 1.1))
        .onTapGesture {
            guard isTop else { return }
            store.wear(idx)
            withAnimation(.easeInOut(duration: 0.15)) { glow = true }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) {
                withAnimation(.easeOut(duration: 0.4)) { glow = false }
            }
        }
        .allowsHitTesting(isTop)
    }

    private func step(_ dir: Int) {
        let n = Outfit.all.count
        store.previewIndex = (store.previewIndex + dir + n) % n
    }
}
