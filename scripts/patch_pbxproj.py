import re, io, glob, os, traceback

os.makedirs('logs', exist_ok=True)
P = 'logs/patch.txt'
io.open(P, 'w', encoding='utf-8').write('')

def out(m):
    print(m)
    io.open(P, 'a', encoding='utf-8').write(str(m) + '\n')

NAME = 'Fovenra'

try:
    OLD_NAMES = ['星境对话', '星境', '星辰']
    for sp in sorted(glob.glob('FovenraApp/*.swift')):
        t = io.open(sp, encoding='utf-8').read()
        o = t
        for bad in OLD_NAMES:
            t = t.replace(bad, NAME)
        t = t.replace('原生 iOS 版 v1.0', '原生 iOS 版 v2.1')
        if t != o:
            io.open(sp, 'w', encoding='utf-8').write(t)
            out('renamed -> ' + sp)
    for sp in glob.glob('FovenraApp/*.swift'):
        t = io.open(sp, encoding='utf-8').read()
        for bad in OLD_NAMES:
            assert bad not in t, 'leftover ' + bad + ' in ' + sp
    out('name sweep clean')

    hp = 'FovenraApp/HomeView.swift'
    h = io.open(hp, encoding='utf-8').read()

    h = h.replace('.font(.system(size: 14.5))', '.font(.system(size: 17))')
    h = h.replace('.lineSpacing(5)', '.lineSpacing(7)')
    h = h.replace('.font(.system(size: 10.5))', '.font(.system(size: 11))')
    h = h.replace('''                TextField(store.config.welcomePlaceholder, text: $draft, axis: .vertical)
                    .lineLimit(1...4)
                    .font(.system(size: 15))''',
'''                TextField(store.config.welcomePlaceholder, text: $draft, axis: .vertical)
                    .lineLimit(1...4)
                    .font(.system(size: 17))''')

    if 'ava_wave_bust' not in h:
        m = re.search(r'    private var avatar: some View \{.*?\n    \}', h, re.S)
        assert m, 'avatar block missing'
        h = h[:m.start()] + '\n'.join([
            '    private var avatar: some View {',
            '        ZStack {',
            '            Circle().fill(Color(hex: 0xE9F1FF))',
            '            RemoteImage(name: "ava_wave_bust", contentMode: .fill)',
            '                .frame(width: 38, height: 38)',
            '        }',
            '        .frame(width: 38, height: 38)',
            '        .clipShape(Circle())',
            '        .overlay(Circle().stroke(Theme.blue.opacity(0.16), lineWidth: 1))',
            '    }',
        ]) + h[m.end():]
        out('avatar replaced')

    if 'scrollDismissesKeyboard' not in h:
        old = '            .coordinateSpace(name: "scrollArea")'
        assert old in h
        h = h.replace(old, old + '\n' + '\n'.join([
            '            .scrollDismissesKeyboard(.interactively)',
            '            .simultaneousGesture(TapGesture().onEnded { hideKeyboard() })',
        ]), 1)
        out('keyboard dismiss added')

    if 'func hideKeyboard' not in h:
        h = h.rstrip() + '\n\n' + '\n'.join([
            'func hideKeyboard() {',
            '    UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder),',
            '                                    to: nil, from: nil, for: nil)',
            '}',
        ]) + '\n'

    if 'import UIKit' not in h:
        h = h.replace('import SwiftUI', 'import SwiftUI\nimport UIKit\nimport PhotosUI', 1)
    elif 'import PhotosUI' not in h:
        h = h.replace('import UIKit', 'import UIKit\nimport PhotosUI', 1)

    if 'store.noticeShown' not in h:
        anchor = '                    LazyVStack(spacing: 14) {'
        assert anchor in h
        h = h.replace(anchor, '\n'.join([
            anchor,
            '                        if store.noticeShown {',
            '                            NoticeCard(title: store.noticeTitle, text: store.noticeBody) {',
            '                                store.dismissNotice()',
            '                            }',
            '                        }',
        ]), 1)
        out('notice card inserted')

    if '@State private var showTools' not in h:
        old = '    @State private var showProfile = false'
        assert old in h, 'showProfile anchor missing'
        h = h.replace(old, old + '\n    @State private var showTools = false', 1)

    if '.sheet(isPresented: $showTools)' not in h:
        old = '        .fullScreenCover(isPresented: $showProfile) {\n            ProfileView().environmentObject(store)\n        }'
        assert old in h, 'fullScreenCover anchor missing'
        h = h.replace(old, old + '\n        .sheet(isPresented: $showTools) {\n            ToolsPanel().environmentObject(store)\n        }', 1)
        out('tools sheet attached')

    if 'showTools = true' not in h:
        old = '                    // 加号：预留给附件，v1 先不做'
        assert old in h, 'plus button anchor missing'
        h = h.replace(old, '                    showTools = true', 1)
        out('plus button opens tools')

    io.open(hp, 'w', encoding='utf-8').write(h)
    out('HomeView base ok')

    if 'struct ToolsPanel' not in h:
        L = []
        A = L.append
        A('')
        A('// MARK: - 工具箱客户端（联网 Agent / 找图 / 看图）')
        A('enum ToolClient {')
        A('    static let base = "https://www.jiapainb678.xyz"')
        A('')
        A('    static func agent(_ q: String) async throws -> (String, [String]) {')
        A('        var r = URLRequest(url: URL(string: base + "/api/agent")!)')
        A('        r.httpMethod = "POST"')
        A('        r.timeoutInterval = 120')
        A('        r.setValue("application/json", forHTTPHeaderField: "Content-Type")')
        A('        r.httpBody = try JSONSerialization.data(withJSONObject: ["messages": [["role": "user", "content": q]]])')
        A('        let (data, _) = try await URLSession.shared.data(for: r)')
        A('        let o = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any] ?? [:]')
        A('        let answer = (o["answer"] as? String) ?? ""')
        A('        var steps: [String] = []')
        A('        if let arr = o["steps"] as? [[String: Any]] {')
        A('            for it in arr { if let s = it["arg"] as? String { steps.append(s) } }')
        A('        }')
        A('        if answer.isEmpty {')
        A('            let hint = (o["error"] as? String) ?? "这次没拿到结果，过会儿再试"')
        A('            throw NSError(domain: "agent", code: 1, userInfo: [NSLocalizedDescriptionKey: hint])')
        A('        }')
        A('        return (answer, steps)')
        A('    }')
        A('')
        A('    static func findImage(_ q: String) async throws -> [String: Any] {')
        A('        var c = URLComponents(string: base + "/api/pic")!')
        A('        c.queryItems = [URLQueryItem(name: "q", value: q)]')
        A('        c.queryItems?.append(URLQueryItem(name: "t", value: String(Int(Date().timeIntervalSince1970))))')
        A('        var r = URLRequest(url: c.url!)')
        A('        r.timeoutInterval = 40')
        A('        let (data, _) = try await URLSession.shared.data(for: r)')
        A('        let o = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any] ?? [:]')
        A('        if (o["ok"] as? Bool) != true {')
        A('            throw NSError(domain: "pic", code: 1, userInfo: [NSLocalizedDescriptionKey: "没找到和这个词对得上的图"]')
        A('        }')
        A('        return o')
        A('    }')
        A('')
        A('    static func look(_ jpeg: Data, q: String) async throws -> String {')
        A('        let b64 = jpeg.base64EncodedString()')
        A('        var r = URLRequest(url: URL(string: base + "/api/vision")!)')
        A('        r.httpMethod = "POST"')
        A('        r.timeoutInterval = 120')
        A('        r.setValue("application/json", forHTTPHeaderField: "Content-Type")')
        A('        r.httpBody = try JSONSerialization.data(withJSONObject: ["image": "data:image/jpeg;base64," + b64, "q": q])')
        A('        let (data, _) = try await URLSession.shared.data(for: r)')
        A('        let o = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any] ?? [:]')
        A('        let a = (o["answer"] as? String) ?? (o["msg"] as? String) ?? ""')
        A('        if a.isEmpty {')
        A('            throw NSError(domain: "vision", code: 1, userInfo: [NSLocalizedDescriptionKey: "这张图没看懂，换一张或加一句说明"]')
        A('        }')
        A('        return a')
        A('    }')
        A('}')
        A('')
        A('// MARK: - 工具箱面板')
        A('struct ToolsPanel: View {')
        A('    @EnvironmentObject var store: AppStore')
        A('    @Environment(\\.dismiss) private var dismiss')
        A('')
        A('    @State private var mode = 0')
        A('    @State private var q = ""')
        A('    @State private var busy = false')
        A('    @State private var answer = ""')
        A('    @State private var steps: [String] = []')
        A('    @State private var picSrc = ""')
        A('    @State private var picTitle = ""')
        A('    @State private var picCredit = ""')
        A('    @State private var photo: PhotosPickerItem? = nil')
        A('    @State private var imageData: Data? = nil')
        A('    @State private var err = ""')
        A('')
        A('    private let modes = ["联网 Agent", "找图", "看图"]')
        A('')
        A('    var body: some View {')
        A('        NavigationStack {')
        A('            ScrollView {')
        A('                VStack(alignment: .leading, spacing: 14) {')
        A('                    Picker("mode", selection: $mode) {')
        A('                        ForEach(0..<modes.count, id: \\.self) { i in Text(modes[i]).tag(i) }')
        A('                    }')
        A('                    .pickerStyle(.segmented)')
        A('                    .onChange(of: mode) { _ in reset() }')
        A('')
        A('                    TextField(mode == 0 ? "让你的 AI 去查、去读，再回答" : (mode == 1 ? "想找什么图，比如 永州 夜景" : "这张图想问什么（可不填）"), text: $q, axis: .vertical)')
        A('                        .lineLimit(1...4)')
        A('                        .font(.system(size: 16))')
        A('                        .padding(12)')
        A('                        .background(RoundedRectangle(cornerRadius: 12).fill(.white))')
        A('                        .overlay(RoundedRectangle(cornerRadius: 12).stroke(Theme.line, lineWidth: 1))')
        A('')
        A('                    if mode == 2 {')
        A('                        PhotosPicker(selection: $photo, matching: .images) {')
        A('                            Label(imageData == nil ? "选一张照片" : "换一张照片", systemImage: "photo")')
        A('                                .font(.system(size: 15, weight: .medium))')
        A('                        }')
        A('                        .onChange(of: photo) { item in')
        A('                            guard let item else { return }')
        A('                            Task {')
        A('                                if let d = try? await item.loadTransferable(type: Data.self),')
        A('                                   let ui = UIImage(data: d),')
        A('                                   let jp = ui.jpegData(compressionQuality: 0.72) {')
        A('                                    await MainActor.run { imageData = jp }')
        A('                                }')
        A('                            }')
        A('                        }')
        A('                    }')
        A('')
        A('                    Button {')
        A('                        run()')
        A('                    } label: {')
        A('                        HStack {')
        A('                            if busy { ProgressView().tint(.white) }')
        A('                            Text(busy ? "在跑…" : "开始")')
        A('                                .font(.system(size: 16, weight: .semibold))')
        A('                        }')
        A('                        .frame(maxWidth: .infinity)')
        A('                        .padding(.vertical, 12)')
        A('                        .background(RoundedRectangle(cornerRadius: 12).fill(Theme.blue))')
        A('                        .foregroundColor(.white)')
        A('                    }')
        A('                    .buttonStyle(.plain)')
        A('                    .disabled(busy)')
        A('')
        A('                    if !err.isEmpty {')
        A('                        Text(err).font(.system(size: 14)).foregroundColor(Color(hex: 0xCF4141))')
        A('                    }')
        A('')
        A('                    if !steps.isEmpty {')
        A('                        VStack(alignment: .leading, spacing: 4) {')
        A('                            ForEach(steps, id: \\.self) { s in')
        A('                                Text("· " + s).font(.system(size: 12.5)).foregroundColor(Theme.ink3)')
        A('                            }')
        A('                        }')
        A('                        .padding(10)')
        A('                        .frame(maxWidth: .infinity, alignment: .leading)')
        A('                        .background(RoundedRectangle(cornerRadius: 10).fill(Color(hex: 0xF4F7FE))))')
        A('                    }')
        A('')
        A('                    if !answer.isEmpty {')
        A('                        Text(answer)')
        A('                            .font(.system(size: 17))')
        A('                            .lineSpacing(7)')
        A('                            .foregroundColor(Theme.ink2)')
        A('                            .padding(14)')
        A('                            .frame(maxWidth: .infinity, alignment: .leading)')
        A('                            .background(RoundedRectangle(cornerRadius: 14).fill(.white))')
        A('                    }')
        A('')
        A('                    if !picSrc.isEmpty {')
        A('                        VStack(alignment: .leading, spacing: 8) {')
        A('                            AsyncImage(url: URL(string: picSrc)) { ph in')
        A('                                if let im = ph.image {')
        A('                                    im.resizable().aspectRatio(contentMode: .fill)')
        A('                                } else {')
        A('                                    Color(hex: 0xEEF2F8)')
        A('                                }')
        A('                            }')
        A('                            .frame(height: 260)')
        A('                            .frame(maxWidth: .infinity)')
        A('                            .clipped()')
        A('                            .clipShape(RoundedRectangle(cornerRadius: 14))')
        A('                            if !picTitle.isEmpty {')
        A('                                Text(picTitle).font(.system(size: 14, weight: .medium)).foregroundColor(Theme.ink)')
        A('                            }')
        A('                            if !picCredit.isEmpty {')
        A('                                Text(picCredit).font(.system(size: 12)).foregroundColor(Theme.ink3)')
        A('                            }')
        A('                            Button {')
        A('                                store.send(q.isEmpty ? "找一张相关的图" : q + "（配图已找到，帮我讲讲它）")')
        A('                                dismiss()')
        A('                            } label: {')
        A('                                Text("拿去问问 AI")')
        A('                                    .font(.system(size: 14, weight: .semibold))')
        A('                                    .foregroundColor(.white)')
        A('                                    .padding(.horizontal, 14)')
        A('                                    .padding(.vertical, 8)')
        A('                                    .background(Capsule().fill(Theme.blue))')
        A('                            }')
        A('                            .buttonStyle(.plain)')
        A('                        }')
        A('                    }')
        A('                }')
        A('                .padding(18)')
        A('            }')
        A('            .background(Theme.bg)')
        A('            .navigationTitle("工具")')
        A('            .navigationBarTitleDisplayMode(.inline)')
        A('            .toolbar {')
        A('                ToolbarItem(placement: .navigationBarTrailing) {')
        A('                    Button("关闭") { dismiss() }')
        A('                }')
        A('            }')
        A('        }')
        A('    }')
        A('')
        A('    private func reset() {')
        A('        answer = ""; steps = []; picSrc = ""; picTitle = ""; picCredit = ""; err = ""')
        A('    }')
        A('')
        A('    private func run() {')
        A('        let query = q.trimmingCharacters(in: .whitespacesAndNewlines)')
        A('        reset()')
        A('        if mode == 2 {')
        A('            guard let data = imageData else { err = "先选一张照片"; return }')
        A('            busy = true')
        A('            Task {')
        A('                do {')
        A('                    let a = try await ToolClient.look(data, q: query)')
        A('                    await MainActor.run { answer = a; busy = false }')
        A('                } catch {')
        A('                    await MainActor.run { err = error.localizedDescription; busy = false }')
        A('                }')
        A('            }')
        A('            return')
        A('        }')
        A('        if query.isEmpty { err = "先写一句要问的"; return }')
        A('        busy = true')
        A('        if mode == 0 {')
        A('            Task {')
        A('                do {')
        A('                    let r = try await ToolClient.agent(query)')
        A('                    await MainActor.run { answer = r.0; steps = r.1; busy = false }')
        A('                } catch {')
        A('                    await MainActor.run { err = error.localizedDescription; busy = false }')
        A('                }')
        A('            }')
        A('        } else {')
        A('            Task {')
        A('                do {')
        A('                    let o = try await ToolClient.findImage(query)')
        A('                    let rel = (o["src"] as? String) ?? ""')
        A('                    let abs = (o["url"] as? String) ?? ""')
        A('                    let shown = abs.isEmpty ? (rel.hasPrefix("/") ? ToolClient.base + rel : rel) : abs')
        A('                    await MainActor.run {')
        A('                        picSrc = shown')
        A('                        picTitle = (o["title"] as? String) ?? ""')
        A('                        picCredit = (o["credit"] as? String) ?? ""')
        A('                        busy = false')
        A('                    }')
        A('                } catch {')
        A('                    await MainActor.run { err = error.localizedDescription; busy = false }')
        A('                }')
        A('            }')
        A('        }')
        A('    }')
        A('}')
        h = h.rstrip() + '\n' + '\n'.join(L) + '\n'
        io.open(hp, 'w', encoding='utf-8').write(h)
        out('ToolsPanel appended, lines = %d' % len(L))
    else:
        out('ToolsPanel already there')

    p = 'FovenraApp.xcodeproj/project.pbxproj'
    s = io.open(p, encoding='utf-8').read()
    s = re.sub(r'INFOPLIST_KEY_CFBundleDisplayName = "[^"]*";',
               'INFOPLIST_KEY_CFBundleDisplayName = "%s";' % NAME, s)
    if 'INFOPLIST_KEY_CFBundleName' not in s:
        s = s.replace('INFOPLIST_KEY_CFBundleDisplayName = "%s";' % NAME,
                      'INFOPLIST_KEY_CFBundleName = "%s";\n\t\t\t\tINFOPLIST_KEY_CFBundleDisplayName = "%s";' % (NAME, NAME))
    else:
        s = re.sub(r'INFOPLIST_KEY_CFBundleName = "[^"]*";',
                   'INFOPLIST_KEY_CFBundleName = "%s";' % NAME, s)
    s = re.sub(r'CURRENT_PROJECT_VERSION = \d+;', 'CURRENT_PROJECT_VERSION = 10;', s)
    if 'ASSETCATALOG_COMPILER_APPICON_NAME' not in s:
        s = s.replace('\t\t\t\tCODE_SIGN_STYLE = Automatic;',
                      '\t\t\t\tASSETCATALOG_COMPILER_APPICON_NAME = AppIcon;\n\t\t\t\tCODE_SIGN_STYLE = Automatic;')
    if 'NSAllowsArbitraryLoads' not in s:
        s = s.replace('\t\t\t\tGENERATE_INFOPLIST_FILE = YES;',
                      '\t\t\t\tGENERATE_INFOPLIST_FILE = YES;\n\t\t\t\tINFOPLIST_KEY_NSAppTransportSecurity_NSAllowsArbitraryLoads = YES;')
    assert s.count('{') == s.count('}'), 'brace mismatch'
    io.open(p, 'w', encoding='utf-8').write(s)
    out('pbxproj ok build 10')

    mp = 'FovenraApp/Models.swift'
    m = io.open(mp, encoding='utf-8').read()
    if 'var announcement' not in m:
        a1 = '    var hiddenTabs: [String]? = nil'
        assert a1 in m
        m = m.replace(a1, '    var announcement: String? = nil\n' + a1, 1)
    if 'var noticeTitle' not in m:
        a2 = '    var announcement: String? = nil'
        assert a2 in m
        m = m.replace(a2, '\n'.join([
            '    var noticeTitle: String? = nil',
            '    var noticeBody: String? = nil',
            '    var noticeVersion: Int? = nil',
            a2,
        ]), 1)
    io.open(mp, 'w', encoding='utf-8').write(m)
    out('Models ok')

    ap = 'FovenraApp/AppStore.swift'
    a = io.open(ap, encoding='utf-8').read()
    if 'noticeShown' not in a:
        a1 = '    @Published var config: RemoteConfig = .fallback'
        assert a1 in a
        a = a.replace(a1, a1 + '\n' + '\n'.join([
            '',
            '    @Published var noticeTitle: String = ""',
            '    @Published var noticeBody: String = ""',
            '    @Published var noticeShown: Bool = false',
        ]), 1)
    if 'func dismissNotice' not in a:
        a2 = '    // MARK: - 持久化'
        assert a2 in a
        a = a.replace(a2, '\n'.join([
            '    func dismissNotice() {',
            '        noticeShown = false',
            '        UserDefaults.standard.set(config.noticeVersion ?? 0, forKey: "noticeSeen")',
            '    }',
            '',
            a2,
        ]), 1)
    if 'noticeSeen' not in a:
        a3 = '            if let m = cfg.models, !m.isEmpty { self.models = m }'
        assert a3 in a
        a = a.replace(a3, '\n'.join([
            a3,
            '            if let nt = cfg.noticeTitle, let nb = cfg.noticeBody, !nt.isEmpty, !nb.isEmpty {',
            '                let nv = cfg.noticeVersion ?? 0',
            '                if nv > UserDefaults.standard.integer(forKey: "noticeSeen") {',
            '                    self.noticeTitle = nt',
            '                    self.noticeBody = nb',
            '                    self.noticeShown = true',
            '                }',
            '            }',
        ]), 1)
    io.open(ap, 'w', encoding='utf-8').write(a)
    out('AppStore ok')
    out('PATCH DONE')

except Exception:
    out('PATCH FAILED')
    out(traceback.format_exc())
    raise
