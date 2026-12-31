import SwiftUI

struct DrawerView: View {
    @EnvironmentObject var store: AppStore
    @Environment(\.dismiss) private var dismiss
    @State private var showSettings = false
    @State private var greetPulse = false

    private struct Item: Identifiable {
        var id = UUID()
        var icon: String
        var title: String
        var sub: String
        var action: () -> Void
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                // 头部：头像 + 名字
                HStack(spacing: 12) {
                    Button {
                        greetPulse = true
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.8) { greetPulse = false }
                    } label: {
                        ZStack {
                            Circle().fill(
                                RadialGradient(colors: [.white, Color(hex: 0xE9F1FF)],
                                               center: UnitPoint(x: 0.5, y: 0.3),
                                               startRadius: 1, endRadius: 40)
                            )
                            RemoteImage(name: "ava_calm", contentMode: .fill)
                                .frame(width: 48, height: 48)
                                .scaleEffect(greetPulse ? 1.08 : 1)
                                .animation(.spring(response: 0.4, dampingFraction: 0.5), value: greetPulse)
                        }
                        .frame(width: 48, height: 48)
                        .clipShape(Circle())
                        .overlay(Circle().stroke(Theme.blue.opacity(0.18), lineWidth: 1))
                    }
                    .buttonStyle(.plain)

                    VStack(alignment: .leading, spacing: 2) {
                        Text(store.displayName)
                            .font(.system(size: 16, weight: .bold))
                            .foregroundColor(Theme.ink)
                        HStack(spacing: 5) {
                            Circle().fill(Theme.ok).frame(width: 6, height: 6)
                            Text("在线 · 正在这台电脑上")
                                .font(.system(size: 11.5))
                                .foregroundColor(Theme.ink3)
                        }
                    }

                    Spacer()

                    Button { dismiss() } label: {
                        Image(systemName: "xmark")
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundColor(Theme.ink3)
                            .frame(width: 30, height: 30)
                            .background(Circle().fill(Theme.gray))
                    }
                    .buttonStyle(.plain)
                }
                .padding(.horizontal, 18)
                .padding(.top, 22)
                .padding(.bottom, 18)

                group("工作", items: [
                    Item(icon: "desktopcomputer", title: "云电脑", sub: "看它实时在做什么") { toastSoon() },
                    Item(icon: "checklist", title: "任务", sub: "进行中 · 需要你 · 已完成") { toastSoon() }
                ])

                group("记忆", items: [
                    Item(icon: "brain", title: "长期记忆", sub: "记着你交代过的事") { toastSoon() },
                    Item(icon: "folder", title: "文件", sub: "它给你做出来的东西") { toastSoon() }
                ])

                group("系统", items: [
                    Item(icon: "cpu", title: "模型", sub: store.model.name + " · 点这里换") { showSettings = true },
                    Item(icon: "slider.horizontal.3", title: "设置", sub: "外观 · 声音 · 关于") { showSettings = true }
                ])

                Spacer(minLength: 30)

                Text("星境对话 · 原生 iOS 版 v1.0")
                    .font(.system(size: 11))
                    .foregroundColor(Theme.ink3)
                    .frame(maxWidth: .infinity)
                    .padding(.bottom, 24)
            }
        }
        .background(Theme.background)
        .sheet(isPresented: $showSettings) {
            SettingsView().environmentObject(store)
        }
    }

    private func group(_ title: String, items: [Item]) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(title)
                .font(.system(size: 11, weight: .semibold))
                .foregroundColor(Theme.ink3)
                .padding(.horizontal, 22)
                .padding(.bottom, 8)

            VStack(spacing: 0) {
                ForEach(Array(items.enumerated()), id: \.element.id) { idx, it in
                    Button { it.action() } label: {
                        HStack(spacing: 12) {
                            ZStack {
                                RoundedRectangle(cornerRadius: 10, style: .continuous)
                                    .fill(Theme.blueSoft)
                                Image(systemName: it.icon)
                                    .font(.system(size: 15, weight: .medium))
                                    .foregroundColor(Theme.blue)
                            }
                            .frame(width: 34, height: 34)

                            VStack(alignment: .leading, spacing: 1) {
                                Text(it.title)
                                    .font(.system(size: 14.5, weight: .medium))
                                    .foregroundColor(Theme.ink)
                                Text(it.sub)
                                    .font(.system(size: 11.5))
                                    .foregroundColor(Theme.ink3)
                            }
                            Spacer()
                            Image(systemName: "chevron.right")
                                .font(.system(size: 12, weight: .semibold))
                                .foregroundColor(Theme.ink3.opacity(0.6))
                        }
                        .padding(.horizontal, 14)
                        .padding(.vertical, 11)
                    }
                    .buttonStyle(.plain)

                    if idx < items.count - 1 {
                        Divider().overlay(Theme.line).padding(.leading, 60)
                    }
                }
            }
            .cardStyle()
            .padding(.horizontal, 18)
            .padding(.bottom, 20)
        }
    }

    private func toastSoon() {
        // v1 这几个入口还没接，先给个能看懂的反馈
        dismiss()
    }
}
