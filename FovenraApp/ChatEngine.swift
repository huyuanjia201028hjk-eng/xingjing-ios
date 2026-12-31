import Foundation

/// 多模型对话引擎：三家协议统一成一个 onDelta 回调。
final class ChatEngine {
    static let shared = ChatEngine()
    private init() {}

    private let session: URLSession = {
        let c = URLSessionConfiguration.default
        c.timeoutIntervalForRequest = 90
        c.waitsForConnectivity = true
        return URLSession(configuration: c)
    }()

    /// 流式对话。onDelta 每来一段文本调一次；返回时抛错表示失败。
    func stream(model: AIModel,
                apiKey: String,
                messages: [ChatMessage],
                system: String,
                onDelta: @escaping (String) -> Void) async throws {

        var req: URLRequest
        switch model.vendor {
        case .openAICompatible: req = try buildOpenAI(model: model, key: apiKey, messages: messages, system: system)
        case .anthropic:        req = try buildAnthropic(model: model, key: apiKey, messages: messages, system: system)
        case .gemini:           req = try buildGemini(model: model, key: apiKey, messages: messages, system: system)
        }

        req.timeoutInterval = 90
        let (bytes, resp) = try await session.bytes(for: req)

        guard let http = resp as? HTTPURLResponse else { throw ChatError.badResponse }
        guard (200..<300).contains(http.statusCode) else {
            var body = ""
            for try await line in bytes.lines { body += line }
            throw ChatError.http(http.statusCode, String(body.prefix(400)))
        }

        for try await line in bytes.lines {
            if let text = Self.parse(line: line, vendor: model.vendor) {
                onDelta(text)
            }
        }
    }

    // MARK: - 请求构造
    private func buildOpenAI(model: AIModel, key: String, messages: [ChatMessage], system: String) throws -> URLRequest {
        guard let url = URL(string: model.endpoint) else { throw ChatError.badURL }
        var r = URLRequest(url: url)
        r.httpMethod = "POST"
        r.setValue("application/json", forHTTPHeaderField: "Content-Type")
        r.setValue("Bearer \(key)", forHTTPHeaderField: "Authorization")

        var arr: [[String: String]] = [["role": "system", "content": system]]
        for m in messages where !m.streaming {
            arr.append(["role": m.role == .me ? "user" : "assistant", "content": m.text])
        }
        let body: [String: Any] = [
            "model": model.id,
            "messages": arr,
            "stream": true,
            "temperature": 0.7
        ]
        r.httpBody = try JSONSerialization.data(withJSONObject: body)
        return r
    }

    private func buildAnthropic(model: AIModel, key: String, messages: [ChatMessage], system: String) throws -> URLRequest {
        guard let url = URL(string: model.endpoint) else { throw ChatError.badURL }
        var r = URLRequest(url: url)
        r.httpMethod = "POST"
        r.setValue("application/json", forHTTPHeaderField: "Content-Type")
        r.setValue(key, forHTTPHeaderField: "x-api-key")
        r.setValue("2023-06-01", forHTTPHeaderField: "anthropic-version")

        let msgs = messages.filter { !$0.streaming }.map {
            ["role": $0.role == .me ? "user" : "assistant", "content": $0.text]
        }
        let body: [String: Any] = [
            "model": model.id,
            "max_tokens": 4096,
            "system": system,
            "messages": msgs,
            "stream": true
        ]
        r.httpBody = try JSONSerialization.data(withJSONObject: body)
        return r
    }

    private func buildGemini(model: AIModel, key: String, messages: [ChatMessage], system: String) throws -> URLRequest {
        guard var comp = URLComponents(string: model.endpoint) else { throw ChatError.badURL }
        var items = comp.queryItems ?? []
        items.append(URLQueryItem(name: "key", value: key))
        items.append(URLQueryItem(name: "alt", value: "sse"))
        comp.queryItems = items
        guard let url = comp.url else { throw ChatError.badURL }

        var r = URLRequest(url: url)
        r.httpMethod = "POST"
        r.setValue("application/json", forHTTPHeaderField: "Content-Type")

        let contents = messages.filter { !$0.streaming }.map {
            ["role": $0.role == .me ? "user" : "model",
             "parts": [["text": $0.text]]]
        }
        let body: [String: Any] = [
            "systemInstruction": ["parts": [["text": system]]],
            "contents": contents
        ]
        r.httpBody = try JSONSerialization.data(withJSONObject: body)
        return r
    }

    // MARK: - SSE 解析
    static func parse(line: String, vendor: AIModel.Vendor) -> String? {
        guard line.hasPrefix("data:") else { return nil }
        let payload = line.dropFirst(5).trimmingCharacters(in: .whitespaces)
        if payload.isEmpty || payload == "[DONE]" { return nil }
        guard let data = payload.data(using: .utf8),
              let obj = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else { return nil }

        switch vendor {
        case .openAICompatible:
            guard let choices = obj["choices"] as? [[String: Any]],
                  let delta = choices.first?["delta"] as? [String: Any],
                  let t = delta["content"] as? String else { return nil }
            return t

        case .anthropic:
            // event: content_block_delta / data: {"delta":{"type":"text_delta","text":"..."}}
            guard let delta = obj["delta"] as? [String: Any],
                  let t = delta["text"] as? String else { return nil }
            return t

        case .gemini:
            guard let candidates = obj["candidates"] as? [[String: Any]],
                  let content = candidates.first?["content"] as? [String: Any],
                  let parts = content["parts"] as? [[String: Any]],
                  let t = parts.first?["text"] as? String else { return nil }
            return t
        }
    }
}

enum ChatError: LocalizedError {
    case badURL, badResponse
    case http(Int, String)
    case noKey

    var errorDescription: String? {
        switch self {
        case .badURL: return "模型地址不对"
        case .badResponse: return "服务器没回话"
        case .http(let code, let body): return "接口报错 \(code)：\(body)"
        case .noKey: return "还没填这个模型的 Key"
        }
    }
}
