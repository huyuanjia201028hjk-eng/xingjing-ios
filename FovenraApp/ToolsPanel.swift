import SwiftUI
import UIKit
import PhotosUI

// MARK: - 工具箱客户端：直连主站那四个接口

enum ToolClient {
    static let base = "https://www.jiapainb678.xyz"

    /// 联网 Agent：它自己决定搜什么、读哪一页，steps 是它走过的路
    static func agent(_ q: String) async throws -> (String, [String]) {
        var r = URLRequest(url: URL(string: base + "/api/agent")!)
        r.httpMethod = "POST"
        r.timeoutInterval = 120
        r.setValue("application/json", forHTTPHeaderField: "Content-Type")
        let payload: [String: Any] = ["messages": [["role": "user", "content": q]]]
        r.httpBody = try JSONSerialization.data(withJSONObject: payload)
        let (data, _) = try await URLSession.shared.data(for: r)
        let o = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any] ?? [:]
        let answer = (o["answer"] as? String) ?? ""
        var steps: [String] = []
        if let arr = o["steps"] as? [[String: Any]] {
            for it in arr {
                if let s = it["arg"] as? String { steps.append(s) }
            }
        }
        if answer.isEmpty {
            let hint = (o["error"] as? String) ?? "这次没拿到结果，过一会儿再试"
            throw NSError(domain: "agent", code: 1, userInfo: [NSLocalizedDescriptionKey: hint])
        }
        return (answer, steps)
    }

    /// 找图：主站自己挑一张最对得上的
    static func findImage(_ q: String) async throws -> [String: Any] {
        var c = URLComponents(string: base + "/api/pic")!
        c.queryItems = [
            URLQueryItem(name: "q", value: q),
            URLQueryItem(name: "t", value: String(Int(Date().timeIntervalSince1970)))
        ]
        var r = URLRequest(url: c.url!)
        r.timeoutInterval = 45
        let (data, _) = try await URLSession.shared.data(for: r)
        let o = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any] ?? [:]
        if (o["ok"] as? Bool) != true {
            throw NSError(domain: "pic", code: 1, userInfo: [NSLocalizedDescriptionKey: "没找到和这个词对得上的图"])
        }
        return o
    }

    /// 看图：一张照片 + 一句想问的话
    static func look(_ jpeg: Data, q: String) async throws -> String {
        let b64 = jpeg.base64EncodedString()
        var r = URLRequest(url: URL(string: base + "/api/vision")!)
        r.httpMethod = "POST"
        r.timeoutInterval = 120
        r.setValue("application/json", forHTTPHeaderField: "Content-Type")
        let payload: [String: Any] = ["image": "data:image/jpeg;base64," + b64, "q": q]
        r.httpBody = try JSONSerialization.data(withJSONObject: payload)
        let (data, _) = try await URLSession.shared.data(for: r)
        let o = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any] ?? [:]
        let a = (o["answer"] as? String) ?? (o["msg"] as? String) ?? ""
        if a.isEmpty {
            throw NSError(domain: "vision", code: 1, userInfo: [NSLocalizedDescriptionKey: "这张图没看懂，换一张或加一句说明"])
        }
        return a
    }
}

// MARK: - 工具箱面板

struct ToolsPanel: View {
    @EnvironmentObject var store: AppStore
    @Environment(\.dismiss) private var dismiss

    @State private var mode = 0
    @State private var q = ""
    @State private var busy = false
    @State private var answer = ""
    @State private var steps: [String] = []
    @State private var picSrc = ""
    @State private var picTitle = ""
    @State private var picCredit = ""
    @State private var photo: PhotosPickerItem? = nil
    @State private var imageData: Data? = nil
    @State private var err = ""

    private let modes = ["联网 Agent", "找图", "看图"]

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    Picker("mode", selection: $mode) {
                        ForEach(0..<modes.count, id: \.self) { i in
                            Text(modes[i]).tag(i)
                        }
                    }
                    .pickerStyle(.segmented)
                    .onChange(of: mode) { _ in reset() }

                    TextField(placeholder, text: $q, axis: .vertical)
                        .lineLimit(1...4)
                        .font(.system(size: 16))
                        .padding(12)
                        .background(RoundedRectangle(cornerRadius: 12).fill(.white))
                        .overlay(RoundedRectangle(cornerRadius: 12).stroke(Theme.line, lineWidth: 1))

                    if mode == 2 {
                        PhotosPicker(selection: $photo, matching: .images) {
                            Label(imageData == nil ? "选一张照片" : "换一张照片", systemImage: "photo")
                                .font(.system(size: 15, weight: .medium))
                        }
                        .onChange(of: photo) { item in
                            guard let item else { return }
                            Task {
                                if let d = try? await item.loadTransferable(type: Data.self),
                                   let ui = UIImage(data: d),
                                   let jp = ui.jpegData(compressionQuality: 0.72) {
                                    await MainActor.run { imageData = jp }
                                }
                            }
                        }
                    }

                    Button {
                        run()
                    } label: {
                        HStack(spacing: 8) {
                            if busy { ProgressView().tint(.white) }
                            Text(busy ? "在跑…" : "开始")
                                .font(.system(size: 16, weight: .semibold))
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                        .background(RoundedRectangle(cornerRadius: 12).fill(Theme.blue))
                        .foregroundColor(.white)
                    }
                    .buttonStyle(.plain)
                    .disabled(busy)

                    if !err.isEmpty {
                        Text(err)
                            .font(.system(size: 14))
                            .foregroundColor(Color(hex: 0xCF4141))
                    }

                    if !steps.isEmpty {
                        VStack(alignment: .leading, spacing: 4) {
                            ForEach(steps, id: \.self) { s in
                                Text("· " + s)
                                    .font(.system(size: 12.5))
                                    .foregroundColor(Theme.ink3)
                            }
                        }
                        .padding(10)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(RoundedRectangle(cornerRadius: 10).fill(Color(hex: 0xF4F7FE)))
                    }

                    if !answer.isEmpty {
                        Text(answer)
                            .font(.system(size: 17))
                            .lineSpacing(7)
                            .foregroundColor(Theme.ink2)
                            .padding(14)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(RoundedRectangle(cornerRadius: 14).fill(.white))
                    }

                    if !picSrc.isEmpty {
                        VStack(alignment: .leading, spacing: 8) {
                            AsyncImage(url: URL(string: picSrc)) { ph in
                                if let im = ph.image {
                                    im.resizable().aspectRatio(contentMode: .fill)
                                } else {
                                    Color(hex: 0xEEF2F8)
                                }
                            }
                            .frame(height: 260)
                            .frame(maxWidth: .infinity)
                            .clipped()
                            .clipShape(RoundedRectangle(cornerRadius: 14))

                            if !picTitle.isEmpty {
                                Text(picTitle)
                                    .font(.system(size: 14, weight: .medium))
                                    .foregroundColor(Theme.ink)
                            }
                            if !picCredit.isEmpty {
                                Text(picCredit)
                                    .font(.system(size: 12))
                                    .foregroundColor(Theme.ink3)
                            }

                            Button {
                                store.send(q.isEmpty ? "这张图你看到了什么" : q + "（图已经找到了，帮我讲讲）")
                                dismiss()
                            } label: {
                                Text("拿去问问 AI")
                                    .font(.system(size: 14, weight: .semibold))
                                    .foregroundColor(.white)
                                    .padding(.horizontal, 14)
                                    .padding(.vertical, 8)
                                    .background(Capsule().fill(Theme.blue))
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
                .padding(18)
            }
            .background(Theme.bg)
            .navigationTitle("工具")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("关闭") { dismiss() }
                }
            }
        }
    }

    private var placeholder: String {
        if mode == 0 { return "让它自己去查、自己去读，再回你" }
        if mode == 1 { return "想找什么图，比如：永州 夜景" }
        return "这张图想问什么（可以不填）"
    }

    private func reset() {
        answer = ""
        steps = []
        picSrc = ""
        picTitle = ""
        picCredit = ""
        err = ""
    }

    private func run() {
        let query = q.trimmingCharacters(in: .whitespacesAndNewlines)
        reset()

        if mode == 2 {
            guard let data = imageData else {
                err = "先选一张照片"
                return
            }
            busy = true
            Task {
                do {
                    let a = try await ToolClient.look(data, q: query)
                    await MainActor.run {
                        answer = a
                        busy = false
                    }
                } catch {
                    await MainActor.run {
                        err = error.localizedDescription
                        busy = false
                    }
                }
            }
            return
        }

        if query.isEmpty {
            err = "先写一句要问的"
            return
        }
        busy = true

        if mode == 0 {
            Task {
                do {
                    let r = try await ToolClient.agent(query)
                    await MainActor.run {
                        answer = r.0
                        steps = r.1
                        busy = false
                    }
                } catch {
                    await MainActor.run {
                        err = error.localizedDescription
                        busy = false
                    }
                }
            }
        } else {
            Task {
                do {
                    let o = try await ToolClient.findImage(query)
                    let full = (o["url"] as? String) ?? ""
                    let rel = (o["src"] as? String) ?? ""
                    let shown = full.isEmpty ? (rel.hasPrefix("/") ? ToolClient.base + rel : rel) : full
                    await MainActor.run {
                        picSrc = shown
                        picTitle = (o["title"] as? String) ?? ""
                        picCredit = (o["credit"] as? String) ?? ""
                        busy = false
                    }
                } catch {
                    await MainActor.run {
                        err = error.localizedDescription
                        busy = false
                    }
                }
            }
        }
    }
}
