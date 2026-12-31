import SwiftUI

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
                            Text(m.name).tag(m.id)
                        }
                    }
                    .onChange(of: store.modelID) { _ in store.save() }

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
                        keyDraft = ""
                    }
                    .disabled(keyDraft.isEmpty)

                    if let k = store.keys[store.model.id], !k.isEmpty {
                        Label("已保存 \(store.model.name) 的 Key", systemImage: "checkmark.seal.fill")
                            .font(.system(size: 12))
                            .foregroundColor(Theme.ok)
                    }
                } header: {
                    Text("模型与密钥")
                } footer: {
                    Text("Key 存在本机 UserDefaults，不上传任何服务器。模型请求从你手机直连厂商。")
                }

                Section {
                    HStack {
                        Text("远端配置")
                        Spacer()
                        Text(store.config.version)
                            .foregroundColor(Theme.ink3)
                    }
                    Button("立即刷新配置") {
                        Task { await store.refreshConfig() }
                    }
                    HStack {
                        Text("名字")
                        Spacer()
                        Text(store.displayName).foregroundColor(Theme.ink3)
                    }
                } header: {
                    Text("热更新")
                } footer: {
                    Text("文案、状态行、模型清单从云端下发，改完下次启动就生效，不用重装。")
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
                        Text("1.0 (1)").foregroundColor(Theme.ink3)
                    }
                    Link("检查更新", destination: URL(string: store.config.updateURL ?? "https://www.jiapainb678.xyz/fovenra/app")!)
                } footer: {
                    Text("自签安装的话，覆盖安装不会丢数据。")
                }
            }
            .navigationTitle("设置")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("关闭") { dismiss() }
                }
            }
            .onAppear {
                keyDraft = store.keys[store.model.id] ?? ""
            }
        }
    }
}
