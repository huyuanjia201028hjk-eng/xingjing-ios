import SwiftUI
import UIKit

struct SettingsView: View {
    @EnvironmentObject var store: AppStore
    @Environment(\.dismiss) private var dismiss

    @State private var keyDraft: String = ""
    @State private var revealKey = false

    var body: some View {
        NavigationView {
            Form {
                Section {
                    Picker("当前模型", selection: $store.modelID) {
                        ForEach(store.models) { m in
                            Text(m.name + (m.needsKey ? "" : "（不用 Key）")).tag(m.id)
                        }
                    }
                    .onChange(of: store.modelID) { _ in store.save() }
                    .onAppear { keyDraft = store.keys[store.model.id] ?? "" }

                    if store.model.needsKey {
                        HStack {
                            if revealKey {
                                TextField("粘贴这个模型的 API Key", text: $keyDraft)
                                    .textInputAutocapitalization(.never)
                                    .autocorrectionDisabled()
                            } else {
                                SecureField("粘贴这个模型的 API Key", text: $keyDraft)
                            }
                            Button {
                                revealKey.toggle()
                            } label: {
                                Image(systemName: revealKey ? "eye.slash" : "eye")
                                    .foregroundColor(Theme.ink3)
                            }
                            .buttonStyle(.plain)
                        }

                        Button("保存 Key") {
                            store.keys[store.model.id] = keyDraft.trimmingCharacters(in: .whitespaces)
                            store.save()
                        }
                        .disabled(keyDraft.isEmpty)

                        if let k = store.keys[store.model.id], !k.isEmpty {
                            Label("已保存 \(store.model.name) 的 Key", systemImage: "checkmark.seal.fill")
                                .font(.system(size: 12))
                                .foregroundColor(Theme.ok)
                        }
                    } else {
                        Label("这个模型不用填 Key，选上直接就能聊", systemImage: "sparkles")
                            .font(.system(size: 12))
                            .foregroundColor(Theme.ok)
                    }
                } header: {
                    Text("模型")
                } footer: {
                    Text("带「不用 Key」的选上直接能聊；其余要填对应厂商的 Key。Key 只存本机，请求从手机直连厂商。")
                }

                Section {
                    HStack {
                        Text("远端配置")
                        Spacer()
                        Text(store.config.version).foregroundColor(Theme.ink3)
                    }
                    Button("立即刷新配置") {
                        Task { await store.refreshConfig() }
                    }
                } header: {
                    Text("热更新")
                } footer: {
                    Text("文案、状态行、模型清单、人物图从云端下发，改完重开 App 就生效，不用重装。")
                }

                Section {
                    Button(role: .destructive) {
                        store.clearChat()
                    } label: {
                        Text("清空对话")
                    }
                }

                Section {
                    HStack {
                        Text("版本")
                        Spacer()
                        Text("1.1").foregroundColor(Theme.ink3)
                    }
                    Button("下载最新安装包") {
                        UIApplication.shared.open(RemoteConfig.ipaURL)
                    }
                } footer: {
                    Text("自签安装做不到在后台自己替换，点这里拿最新 ipa，用全能签覆盖安装，聊天记录不丢。")
                }
            }
            .navigationTitle("设置")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("关闭") { dismiss() }
                }
            }
        }
    }
}
