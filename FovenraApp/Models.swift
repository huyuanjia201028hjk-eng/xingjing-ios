import Foundation

// MARK: - 消息
struct ChatMessage: Identifiable, Codable, Equatable {
    var id: UUID = UUID()
    var role: Role
    var text: String
    var date: Date = Date()
    var voiceSeconds: Int? = nil
    var streaming: Bool = false

    enum Role: String, Codable { case me, ai }
}

// MARK: - 衣服
struct Outfit: Identifiable, Codable, Equatable {
    var id: String
    var name: String
    var desc: String
    var standImage: String
    var workImage: String

    static let all: [Outfit] = [
        .init(id: "norm",       name: "白毛衣",   desc: "出厂那件，最干净",
              standImage: "norm_stand", workImage: "norm_code"),
        .init(id: "of_hoodie",  name: "深蓝卫衣", desc: "干起活来穿它",
              standImage: "of_hoodie",  workImage: "a_hoodie_code"),
        .init(id: "of_coat",    name: "米色大衣", desc: "出门见人用的",
              standImage: "of_coat",    workImage: "a_coat_code"),
        .init(id: "of_cardigan",name: "雾蓝开衫", desc: "松一口气的样子",
              standImage: "of_cardigan",workImage: "a_cardigan_code"),
        .init(id: "of_suit",    name: "藏青西装", desc: "要正式的时候穿",
              standImage: "of_suit",    workImage: "a_suit_code"),
        .init(id: "of_jacket",  name: "黑短夹克", desc: "晚上出门穿",
              standImage: "of_jacket",  workImage: "a_jacket_code"),
        .init(id: "of_cargo",   name: "墨绿工装", desc: "干粗活穿",
              standImage: "of_cargo",   workImage: "a_cargo_code"),
        .init(id: "of_polo",    name: "奶白Polo", desc: "热天穿",
              standImage: "of_polo",    workImage: "a_polo_code"),
    ]
}

// MARK: - 模型
struct AIModel: Identifiable, Codable, Equatable, Hashable {
    var id: String
    var name: String
    var vendor: Vendor
    var endpoint: String
    var needsKey: Bool = true

    enum Vendor: String, Codable {
        case openAICompatible   // OpenAI / DeepSeek / SiliconFlow / Moonshot / 智谱 / Ollama / Pollinations
        case anthropic
        case gemini
    }

    static let presets: [AIModel] = [
        // ── 免 Key，装上直接能用 ──
        .init(id: "openai", name: "免 Key 试用", vendor: .openAICompatible,
              endpoint: "https://text.pollinations.ai/openai", needsKey: false),

        // ── 开源模型（SiliconFlow 一个 Key 全部通用）──
        .init(id: "deepseek-ai/DeepSeek-V3", name: "开源 · DeepSeek V3", vendor: .openAICompatible,
              endpoint: "https://api.siliconflow.cn/v1/chat/completions"),
        .init(id: "deepseek-ai/DeepSeek-R1", name: "开源 · DeepSeek R1", vendor: .openAICompatible,
              endpoint: "https://api.siliconflow.cn/v1/chat/completions"),
        .init(id: "Qwen/Qwen2.5-72B-Instruct", name: "开源 · Qwen2.5 72B", vendor: .openAICompatible,
              endpoint: "https://api.siliconflow.cn/v1/chat/completions"),
        .init(id: "Qwen/Qwen2.5-Coder-32B-Instruct", name: "开源 · Qwen Coder 32B", vendor: .openAICompatible,
              endpoint: "https://api.siliconflow.cn/v1/chat/completions"),
        .init(id: "Qwen/QwQ-32B", name: "开源 · QwQ 32B", vendor: .openAICompatible,
              endpoint: "https://api.siliconflow.cn/v1/chat/completions"),
        .init(id: "THUDM/GLM-4-9B-32K", name: "开源 · GLM-4 9B", vendor: .openAICompatible,
              endpoint: "https://api.siliconflow.cn/v1/chat/completions"),
        .init(id: "meta-llama/Llama-3.3-70B-Instruct", name: "开源 · Llama 3.3 70B", vendor: .openAICompatible,
              endpoint: "https://api.siliconflow.cn/v1/chat/completions"),
        .init(id: "mistralai/Mistral-7B-Instruct-v0.3", name: "开源 · Mistral 7B", vendor: .openAICompatible,
              endpoint: "https://api.siliconflow.cn/v1/chat/completions"),

        // ── 商业模型（各自官方 Key）──
        .init(id: "gpt-4o-mini", name: "GPT-4o mini", vendor: .openAICompatible,
              endpoint: "https://api.openai.com/v1/chat/completions"),
        .init(id: "gpt-4o", name: "GPT-4o", vendor: .openAICompatible,
              endpoint: "https://api.openai.com/v1/chat/completions"),
        .init(id: "deepseek-chat", name: "DeepSeek V3（官方）", vendor: .openAICompatible,
              endpoint: "https://api.deepseek.com/v1/chat/completions"),
        .init(id: "deepseek-reasoner", name: "DeepSeek R1（官方）", vendor: .openAICompatible,
              endpoint: "https://api.deepseek.com/v1/chat/completions"),
        .init(id: "moonshot-v1-8k", name: "Kimi 8k", vendor: .openAICompatible,
              endpoint: "https://api.moonshot.cn/v1/chat/completions"),
        .init(id: "glm-4-plus", name: "智谱 GLM-4 Plus", vendor: .openAICompatible,
              endpoint: "https://open.bigmodel.cn/api/paas/v4/chat/completions"),
        .init(id: "claude-sonnet-4-20250514", name: "Claude Sonnet 4", vendor: .anthropic,
              endpoint: "https://api.anthropic.com/v1/messages"),
        .init(id: "gemini-2.0-flash", name: "Gemini 2.0 Flash", vendor: .gemini,
              endpoint: "https://generativelanguage.googleapis.com/v1beta/models/gemini-2.0-flash:streamGenerateContent"),

        // ── 本地（iPhone 上一般连不上，桌面跑 Ollama 才有意义）──
        .init(id: "llama3.1", name: "本地 Ollama", vendor: .openAICompatible,
              endpoint: "http://127.0.0.1:11434/v1/chat/completions"),
    ]
}

// MARK: - 远端配置（热更新用）
struct RemoteConfig: Codable {
    var version: String = "1"
    var displayName: String = "星境对话"
    var statusLine: String = "正在这台电脑上写代码"
    var welcomePlaceholder: String = "今天想做什么？"
    var systemPrompt: String = "你是星境对话，一个在云电脑上替用户干活的助手。说话直接，不寒暄，不说套话。"
    var updateURL: String? = nil
    var latestBuild: Int = 1
    var models: [AIModel]? = nil
    var hiddenTabs: [String]? = nil

    static let fallback = RemoteConfig()

    static let configURL = URL(string: "https://www.jiapainb678.xyz/config/fovenra.json")!
    static let ipaURL = URL(string: "https://github.com/huyuanjia201028hjk-eng/xingjing-ios/releases/download/latest/FovenraApp.ipa")!
}
