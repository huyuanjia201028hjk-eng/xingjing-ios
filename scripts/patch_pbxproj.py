import re, io, glob, os, traceback

os.makedirs('logs', exist_ok=True)
P = 'logs/patch.txt'
NL = chr(10)
T = chr(9)
io.open(P, 'w', encoding='utf-8').write('')


def out(m):
    print(m)
    io.open(P, 'a', encoding='utf-8').write(str(m) + NL)


NAME = 'Fovenra'
BF = 'AABBCC0000000000000000B1'
FR = 'AABBCC0000000000000000B2'
assert len(BF) == 24 and len(FR) == 24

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
    h = h.replace(NL.join([
        '                TextField(store.config.welcomePlaceholder, text: $draft, axis: .vertical)',
        '                    .lineLimit(1...4)',
        '                    .font(.system(size: 15))',
    ]), NL.join([
        '                TextField(store.config.welcomePlaceholder, text: $draft, axis: .vertical)',
        '                    .lineLimit(1...4)',
        '                    .font(.system(size: 17))',
    ]))

    if 'ava_wave_bust' not in h:
        m = re.search(r'    private var avatar: some View ' + chr(92) + '{.*?' + NL + r'    ' + chr(92) + '}', h, re.S)
        assert m, 'avatar block missing'
        h = h[:m.start()] + NL.join([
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
        assert old in h, 'coordinateSpace anchor missing'
        h = h.replace(old, old + NL + NL.join([
            '            .scrollDismissesKeyboard(.interactively)',
            '            .simultaneousGesture(TapGesture().onEnded { hideKeyboard() })',
        ]), 1)
        out('keyboard dismiss added')

    if 'func hideKeyboard' not in h:
        h = h.rstrip() + NL + NL + NL.join([
            'func hideKeyboard() {',
            '    UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder),',
            '                                    to: nil, from: nil, for: nil)',
            '}',
        ]) + NL

    if 'import UIKit' not in h:
        h = h.replace('import SwiftUI', 'import SwiftUI' + NL + 'import UIKit', 1)

    if 'store.noticeShown' not in h:
        anchor = '                    LazyVStack(spacing: 14) {'
        assert anchor in h, 'LazyVStack anchor missing'
        h = h.replace(anchor, NL.join([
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
        h = h.replace(old, old + NL + '    @State private var showTools = false', 1)

    if '.sheet(isPresented: $showTools)' not in h:
        old = NL.join([
            '        .fullScreenCover(isPresented: $showProfile) {',
            '            ProfileView().environmentObject(store)',
            '        }',
        ])
        assert old in h, 'fullScreenCover anchor missing'
        h = h.replace(old, old + NL + NL.join([
            '        .sheet(isPresented: $showTools) {',
            '            ToolsPanel().environmentObject(store)',
            '        }',
        ]), 1)
        out('tools sheet attached')

    if 'showTools = true' not in h:
        old = '                    // 加号：预留给附件，v1 先不做'
        assert old in h, 'plus anchor missing'
        h = h.replace(old, '                    showTools = true', 1)
        out('plus opens tools')

    io.open(hp, 'w', encoding='utf-8').write(h)
    out('HomeView ok')

    p = 'FovenraApp.xcodeproj/project.pbxproj'
    s = io.open(p, encoding='utf-8').read()

    if 'ToolsPanel.swift' not in s:
        anchor = '/* Begin PBXBuildFile section */' + NL
        assert anchor in s, 'PBXBuildFile section missing'
        s = s.replace(anchor, anchor + '        ' + BF + ' /* ToolsPanel.swift in Sources */ = {isa = PBXBuildFile; fileRef = ' + FR + ' /* ToolsPanel.swift */; };' + NL, 1)

        anchor = '/* Begin PBXFileReference section */' + NL
        assert anchor in s, 'PBXFileReference section missing'
        s = s.replace(anchor, anchor + '        ' + FR + ' /* ToolsPanel.swift */ = {isa = PBXFileReference; lastKnownFileType = sourcecode.swift; path = ToolsPanel.swift; sourceTree = "<group>"; };' + NL, 1)

        s = re.sub(r'([ ' + T + r']*)5F106D49CA6DDCF3EC026812 /' + chr(42) + r' HomeView' + chr(92) + r'.swift ' + chr(42) + r'*/,' + NL,
                   lambda m: m.group(0) + m.group(1) + FR + ' /* ToolsPanel.swift */,' + NL, s, count=1)
        s = re.sub(r'([ ' + T + r']*)70422568E97DD3F44BE19197 /' + chr(42) + r' HomeView' + chr(92) + r'.swift in Sources ' + chr(42) + r'*/,' + NL,
                   lambda m: m.group(0) + m.group(1) + BF + ' /* ToolsPanel.swift in Sources */,' + NL, s, count=1)
        out('ToolsPanel registered in pbxproj')

    assert s.count('ToolsPanel.swift') >= 4, 'ToolsPanel not fully wired'
    assert s.count('{') == s.count('}'), 'brace mismatch'

    s = re.sub(r'INFOPLIST_KEY_CFBundleDisplayName = "[^"]*";',
               'INFOPLIST_KEY_CFBundleDisplayName = "' + NAME + '";', s)
    if 'INFOPLIST_KEY_CFBundleName' not in s:
        s = s.replace('INFOPLIST_KEY_CFBundleDisplayName = "' + NAME + '";',
                      'INFOPLIST_KEY_CFBundleName = "' + NAME + '";' + NL + '                INFOPLIST_KEY_CFBundleDisplayName = "' + NAME + '";')
    else:
        s = re.sub(r'INFOPLIST_KEY_CFBundleName = "[^"]*";',
                   'INFOPLIST_KEY_CFBundleName = "' + NAME + '";', s)
    s = re.sub(r'CURRENT_PROJECT_VERSION = ' + chr(92) + 'd+;', 'CURRENT_PROJECT_VERSION = 10;', s)
    if 'ASSETCATALOG_COMPILER_APPICON_NAME' not in s:
        s = s.replace(T + T + T + T + 'CODE_SIGN_STYLE = Automatic;',
                      T + T + T + T + 'ASSETCATALOG_COMPILER_APPICON_NAME = AppIcon;' + NL + T + T + T + T + 'CODE_SIGN_STYLE = Automatic;')
    if 'NSAllowsArbitraryLoads' not in s:
        s = s.replace(T + T + T + T + 'GENERATE_INFOPLIST_FILE = YES;',
                      T + T + T + T + 'GENERATE_INFOPLIST_FILE = YES;' + NL + T + T + T + T + 'INFOPLIST_KEY_NSAppTransportSecurity_NSAllowsArbitraryLoads = YES;')
    io.open(p, 'w', encoding='utf-8').write(s)
    out('pbxproj ok build 10')

    mp = 'FovenraApp/Models.swift'
    m = io.open(mp, encoding='utf-8').read()
    if 'var announcement' not in m:
        a1 = '    var hiddenTabs: [String]? = nil'
        assert a1 in m, 'hiddenTabs anchor missing'
        m = m.replace(a1, '    var announcement: String? = nil' + NL + a1, 1)
    if 'var noticeTitle' not in m:
        a2 = '    var announcement: String? = nil'
        assert a2 in m, 'announcement anchor missing'
        m = m.replace(a2, NL.join([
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
        assert a1 in a, 'config anchor missing'
        a = a.replace(a1, a1 + NL + NL.join([
            '',
            '    @Published var noticeTitle: String = ""',
            '    @Published var noticeBody: String = ""',
            '    @Published var noticeShown: Bool = false',
        ]), 1)
    if 'func dismissNotice' not in a:
        a2 = '    // MARK: - 持久化'
        assert a2 in a, 'persist anchor missing'
        a = a.replace(a2, NL.join([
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
        a = a.replace(a3, NL.join([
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
