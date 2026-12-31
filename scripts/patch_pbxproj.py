import re, io, glob, os, traceback

# 任何一步出问题都把现场写进 logs/patch.txt，靠 push diagnostics 步骤提交回仓库，方便定位
os.makedirs('logs', exist_ok=True)
P = 'logs/patch.txt'
io.open(P, 'w', encoding='utf-8').write('')

def out(m):
    print(m)
    io.open(P, 'a', encoding='utf-8').write(str(m) + '\n')

NAME = 'Fovenra'

try:
    # ── 1. 全局改名 ──
    OLD_NAMES = ['星境对话', '星境', '星辰']
    for sp in sorted(glob.glob('FovenraApp/*.swift')):
        t = io.open(sp, encoding='utf-8').read()
        o = t
        for bad in OLD_NAMES:
            t = t.replace(bad, NAME)
        t = t.replace('原生 iOS 版 v1.0', '原生 iOS 版 v2.0')
        if t != o:
            io.open(sp, 'w', encoding='utf-8').write(t)
            out('renamed -> ' + sp)
    for sp in glob.glob('FovenraApp/*.swift'):
        t = io.open(sp, encoding='utf-8').read()
        for bad in OLD_NAMES:
            assert bad not in t, 'leftover ' + bad + ' in ' + sp
    out('name sweep clean')

    # ── 2. 聊天界面 ──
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
        new_avatar = '\n'.join([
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
        ])
        h = h[:m.start()] + new_avatar + h[m.end():]
        out('avatar replaced')

    if 'scrollDismissesKeyboard' not in h:
        old = '            .coordinateSpace(name: "scrollArea")'
        assert old in h, 'coordinateSpace anchor missing'
        h = h.replace(old, old + '\n' + '\n'.join([
            '            .scrollDismissesKeyboard(.interactively)',
            '            .simultaneousGesture(TapGesture().onEnded { hideKeyboard() })',
        ]), 1)
        out('keyboard dismiss added')

    if 'func hideKeyboard' not in h:
        h = h.rstrip() + '\n\n' + '\n'.join([
            '// 点空白处 / 下滑消息区，把键盘收起来',
            'func hideKeyboard() {',
            '    UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder),',
            '                                    to: nil, from: nil, for: nil)',
            '}',
        ]) + '\n'
        out('hideKeyboard added')

    if 'import UIKit' not in h:
        h = h.replace('import SwiftUI', 'import SwiftUI\nimport UIKit', 1)

    if 'store.noticeShown' not in h:
        anchor = '                    LazyVStack(spacing: 14) {'
        assert anchor in h, 'LazyVStack anchor missing'
        h = h.replace(anchor, '\n'.join([
            anchor,
            '                        if store.noticeShown {',
            '                            NoticeCard(title: store.noticeTitle, text: store.noticeBody) {',
            '                                store.dismissNotice()',
            '                            }',
            '                        }',
        ]), 1)
        out('notice card inserted into list')

    if 'struct NoticeCard: View' not in h:
        h = h.rstrip() + '\n\n' + '\n'.join([
            '// MARK: - 更新公告卡',
            'struct NoticeCard: View {',
            '    var title: String',
            '    var text: String',
            '    var onClose: () -> Void',
            '',
            '    var body: some View {',
            '        VStack(alignment: .leading, spacing: 10) {',
            '            HStack(spacing: 6) {',
            '                Image(systemName: "sparkles")',
            '                Text("更新公告")',
            '                    .font(.system(size: 12, weight: .semibold))',
            '                Spacer()',
            '            }',
            '            .foregroundColor(.white)',
            '            .padding(.horizontal, 11)',
            '            .padding(.vertical, 6)',
            '            .background(Capsule().fill(Theme.blue))',
            '',
            '            Text(title)',
            '                .font(.system(size: 18, weight: .bold))',
            '                .foregroundColor(Theme.ink)',
            '',
            '            Text(text)',
            '                .font(.system(size: 14))',
            '                .lineSpacing(6)',
            '                .foregroundColor(Theme.ink2)',
            '                .fixedSize(horizontal: false, vertical: true)',
            '',
            '            HStack(spacing: 10) {',
            '                Button {',
            '                    UIApplication.shared.open(RemoteConfig.ipaURL)',
            '                } label: {',
            '                    Text("下载最新包")',
            '                        .font(.system(size: 14, weight: .semibold))',
            '                        .foregroundColor(.white)',
            '                        .padding(.horizontal, 15)',
            '                        .padding(.vertical, 9)',
            '                        .background(Capsule().fill(Theme.blue))',
            '                }',
            '                Button(action: onClose) {',
            '                    Text("知道了")',
            '                        .font(.system(size: 14))',
            '                        .foregroundColor(Theme.ink3)',
            '                        .padding(.horizontal, 12)',
            '                        .padding(.vertical, 9)',
            '                }',
            '                Spacer()',
            '            }',
            '            .buttonStyle(.plain)',
            '        }',
            '        .padding(16)',
            '        .frame(maxWidth: .infinity, alignment: .leading)',
            '        .background(RoundedRectangle(cornerRadius: 18, style: .continuous).fill(.white))',
            '        .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).stroke(Theme.line, lineWidth: 1))',
            '        .shadow(color: Theme.blue.opacity(0.10), radius: 14, x: 0, y: 6)',
            '    }',
            '}',
        ]) + '\n'
        out('NoticeCard struct appended')

    io.open(hp, 'w', encoding='utf-8').write(h)
    out('HomeView ok, NoticeCard refs = %d' % h.count('NoticeCard'))

    # ── 3. pbxproj ──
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
    s = re.sub(r'CURRENT_PROJECT_VERSION = \d+;', 'CURRENT_PROJECT_VERSION = 9;', s)
    if 'ASSETCATALOG_COMPILER_APPICON_NAME' not in s:
        s = s.replace('\t\t\t\tCODE_SIGN_STYLE = Automatic;',
                      '\t\t\t\tASSETCATALOG_COMPILER_APPICON_NAME = AppIcon;\n\t\t\t\tCODE_SIGN_STYLE = Automatic;')
    if 'NSAllowsArbitraryLoads' not in s:
        s = s.replace('\t\t\t\tGENERATE_INFOPLIST_FILE = YES;',
                      '\t\t\t\tGENERATE_INFOPLIST_FILE = YES;\n\t\t\t\tINFOPLIST_KEY_NSAppTransportSecurity_NSAllowsArbitraryLoads = YES;')
    out('brace balance ok? %s' % (s.count('{') == s.count('}')))
    assert s.count('{') == s.count('}'), 'brace mismatch'
    io.open(p, 'w', encoding='utf-8').write(s)
    out('pbxproj ok build 9')

    # ── 4. Models.swift 字段 ──
    mp = 'FovenraApp/Models.swift'
    m = io.open(mp, encoding='utf-8').read()
    if 'var announcement' not in m:
        a1 = '    var hiddenTabs: [String]? = nil'
        assert a1 in m, 'hiddenTabs anchor missing'
        m = m.replace(a1, '    var announcement: String? = nil\n' + a1, 1)
    if 'var noticeTitle' not in m:
        a2 = '    var announcement: String? = nil'
        assert a2 in m, 'announcement anchor missing'
        m = m.replace(a2, '\n'.join([
            '    var noticeTitle: String? = nil',
            '    var noticeBody: String? = nil',
            '    var noticeVersion: Int? = nil',
            a2,
        ]), 1)
    io.open(mp, 'w', encoding='utf-8').write(m)
    out('Models ok')

    # ── 5. AppStore.swift 公告状态 ──
    ap = 'FovenraApp/AppStore.swift'
    a = io.open(ap, encoding='utf-8').read()
    if 'noticeShown' not in a:
        a1 = '    @Published var config: RemoteConfig = .fallback'
        assert a1 in a, 'config anchor missing'
        a = a.replace(a1, a1 + '\n' + '\n'.join([
            '',
            '    @Published var noticeTitle: String = ""',
            '    @Published var noticeBody: String = ""',
            '    @Published var noticeShown: Bool = false',
        ]), 1)
    if 'func dismissNotice' not in a:
        a2 = '    // MARK: - 持久化'
        assert a2 in a, 'persist anchor missing'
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
        assert a3 in a, 'models anchor missing'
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
