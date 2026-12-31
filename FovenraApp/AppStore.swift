import SwiftUI
import Combine

/// 全局状态：消息、人设、模型、远端配置都在这里。
@MainActor
final class AppStore: ObservableObject {
    // 会话
    @Published var messages: [ChatMessage] = []
    @Published var sending = false
    @Published var errorLine: String?

    // 人设
    @Published var displayName: String = "星境对话"
    @Published var outfitIndex: Int = 0
    @Published var previewIndex: Int = 0
    @Published var statusLine: String = "正在这台电脑上写代码"

    // 模型
    @Published var modelID: String = "openai"
    @Published var models: [AIModel] = AIModel.presets
    @Published var keys: [String: String] = [:]

    // 远端配置
    @Published var config: RemoteConfig = .fallback

    var outfit: Outfit { Outfit.all[min(outfitIndex, Outfit.all.count - 1)] }
    var previewOutfit: Outfit { Outfit.all[min(previewIndex, Outfit.all.count - 1)] }
    var model: AIModel { models.first { $0.id == modelID } ?? models[0] }

    private let storeKey = "fovenra.store.v1"

    init() {
        load()
        Task { await refreshConfig() }
    }

    // MARK: - 发送
    func send(_ text: String) {
        let t = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !t.isEmpty, !sending else { return }

        messages.append(.init(role: .me, text: t))
        let placeholder = ChatMessage(role: .ai, text: "", streaming: true)
        messages.append(placeholder)
        let pid = placeholder.id
        sending = true
        errorLine = nil

        Task {
            let key = keys[model.id] ?? keys["__shared__"] ?? ""
            do {
                if model.needsKey && key.isEmpty { throw ChatError.noKey }
                var acc = ""
                try await ChatEngine.shared.stream(
                    model: model,
                    apiKey: key,
                    messages: Array(messages.dropLast()),
                    system: config.systemPrompt
                ) { delta in
                    acc += delta
                    Task { @MainActor in
                        if let i = self.messages.firstIndex(where: { $0.id == pid }) {
                            self.messages[i].text = acc
                        }
                    }
                }
                await MainActor.run {
                    if let i = self.messages.firstIndex(where: { $0.id == pid }) {
                        self.messages[i].streaming = false
                        if self.messages[i].text.isEmpty { self.messages[i].text = "（没收到内容）" }
                    }
                    self.sending = false
                    self.save()
                }
            } catch {
                await MainActor.run {
                    if let i = self.messages.firstIndex(where: { $0.id == pid }) { self.messages.remove(at: i) }
                    self.sending = false
                    self.errorLine = (error as? LocalizedError)?.errorDescription ?? error.localizedDescription
                }
            }
        }
    }

    func stopStreaming() { sending = false }

    // MARK: - 人设
    func wear(_ idx: Int) {
        outfitIndex = idx
        previewIndex = idx
        save()
    }

    // MARK: - 远端配置
    func refreshConfig() async {
        var req = URLRequest(url: RemoteConfig.configURL)
        req.timeoutInterval = 8
        req.cachePolicy = .reloadIgnoringLocalCacheData
        guard let (data, _) = try? await URLSession.shared.data(for: req),
              let cfg = try? JSONDecoder().decode(RemoteConfig.self, from: data) else { return }
        await MainActor.run {
            self.config = cfg
            if !cfg.displayName.isEmpty { self.displayName = cfg.displayName }
            if !cfg.statusLine.isEmpty { self.statusLine = cfg.statusLine }
            if let m = cfg.models, !m.isEmpty { self.models = m }
            // 选中的模型如果已经不在列表里，自动换到第一个（免 Key 那个）
            if !self.models.contains(where: { $0.id == self.modelID }) {
                self.modelID = self.models.first?.id ?? self.modelID
            }
        }
    }

    // MARK: - 持久化
    private struct Snapshot: Codable {
        var messages: [ChatMessage]
        var displayName: String
        var outfitIndex: Int
        var modelID: String
        var keys: [String: String]
    }

    func save() {
        let snap = Snapshot(messages: messages, displayName: displayName,
                            outfitIndex: outfitIndex, modelID: modelID, keys: keys)
        if let d = try? JSONEncoder().encode(snap) {
            UserDefaults.standard.set(d, forKey: storeKey)
        }
    }

    func load() {
        guard let d = UserDefaults.standard.data(forKey: storeKey),
              let s = try? JSONDecoder().decode(Snapshot.self, from: d) else { return }
        messages = s.messages.filter { !$0.streaming }
        displayName = s.displayName
        outfitIndex = s.outfitIndex
        previewIndex = s.outfitIndex
        modelID = s.modelID
        keys = s.keys
    }

    func clearChat() {
        messages = []
        save()
    }
}
