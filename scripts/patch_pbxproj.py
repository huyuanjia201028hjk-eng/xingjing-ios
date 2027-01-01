import re, io, glob, os, traceback

os.makedirs('logs', exist_ok=True)
P = 'logs/patch.txt'
NL = chr(10)
T = chr(9)
BS = chr(92)
io.open(P, 'w', encoding='utf-8').write('')


def out(m):
    print(m)
    io.open(P, 'a', encoding='utf-8').write(str(m) + NL)


NAME = 'Fovenra'
BF = 'AABBCC0000000000000000B1'
FR = 'AABBCC0000000000000000B2'

try:
    OLD = ['星境对话', '星境', '星辰']
    for sp in sorted(glob.glob('FovenraApp/*.swift')):
        t = io.open(sp, encoding='utf-8').read()
        o = t
        for b in OLD:
            t = t.replace(b, NAME)
        t = t.replace('原生 iOS 版 v1.0', '原生 iOS 版 v2.1')
        if t != o:
            io.open(sp, 'w', encoding='utf-8').write(t)
            out('renamed ' + sp)
    for sp in glob.glob('FovenraApp/*.swift'):
        t = io.open(sp, encoding='utf-8').read()
        for b in OLD:
            assert b not in t, 'leftover ' + b + ' in ' + sp
    out('name sweep clean')

    p = 'FovenraApp.xcodeproj/project.pbxproj'
    s = io.open(p, encoding='utf-8').read()
    if 'ToolsPanel.swift' not in s:
        a = '/* Begin PBXBuildFile section */' + NL
        s = s.replace(a, a + '        ' + BF + ' /* ToolsPanel.swift in Sources */ = {isa = PBXBuildFile; fileRef = ' + FR + ' /* ToolsPanel.swift */; };' + NL, 1)
        a = '/* Begin PBXFileReference section */' + NL
        s = s.replace(a, a + '        ' + FR + ' /* ToolsPanel.swift */ = {isa = PBXFileReference; lastKnownFileType = sourcecode.swift; path = ToolsPanel.swift; sourceTree = "<group>"; };' + NL, 1)
        buf = []
        dg = False
        ds = False
        for ln in s.split(NL):
            buf.append(ln)
            if not dg and '5F106D49CA6DDCF3EC026812' in ln and ln.rstrip().endswith(','):
                buf.append(ln[:len(ln) - len(ln.lstrip())] + FR + ' /* ToolsPanel.swift */,')
                dg = True
            elif not ds and '70422568E97DD3F44BE19197' in ln and ln.rstrip().endswith(','):
                buf.append(ln[:len(ln) - len(ln.lstrip())] + BF + ' /* ToolsPanel.swift in Sources */,')
                ds = True
        assert dg and ds, 'pbxproj anchors missing'
        s = NL.join(buf)
        out('ToolsPanel registered')

    assert s.count('ToolsPanel.swift') >= 4, 'ToolsPanel not wired'
    s = re.sub(r'INFOPLIST_KEY_CFBundleDisplayName = "[^"]*";',
               'INFOPLIST_KEY_CFBundleDisplayName = "' + NAME + '";', s)
    if 'INFOPLIST_KEY_CFBundleName' not in s:
        s = s.replace('INFOPLIST_KEY_CFBundleDisplayName = "' + NAME + '";',
                      'INFOPLIST_KEY_CFBundleName = "' + NAME + '";' + NL + '                INFOPLIST_KEY_CFBundleDisplayName = "' + NAME + '";')
    s = re.sub(r'CURRENT_PROJECT_VERSION = ' + BS + 'd+;', 'CURRENT_PROJECT_VERSION = 11;', s)
    if 'ASSETCATALOG_COMPILER_APPICON_NAME' not in s:
        s = s.replace(T * 4 + 'CODE_SIGN_STYLE = Automatic;',
                      T * 4 + 'ASSETCATALOG_COMPILER_APPICON_NAME = AppIcon;' + NL + T * 4 + 'CODE_SIGN_STYLE = Automatic;')
    if 'NSAllowsArbitraryLoads' not in s:
        s = s.replace(T * 4 + 'GENERATE_INFOPLIST_FILE = YES;',
                      T * 4 + 'GENERATE_INFOPLIST_FILE = YES;' + NL + T * 4 + 'INFOPLIST_KEY_NSAppTransportSecurity_NSAllowsArbitraryLoads = YES;')

    # 连接器所需权限说明：缺了会在调用那一刻直接崩，不是报错
    PERMS = [
        ('NSCalendarsUsageDescription', '读取你的日程，帮你安排和提醒'),
        ('NSCalendarsFullAccessUsageDescription', '读取你的日程，帮你安排和提醒'),
        ('NSRemindersUsageDescription', '读取提醒事项，帮你记事'),
        ('NSRemindersFullAccessUsageDescription', '读取提醒事项，帮你记事'),
        ('NSContactsUsageDescription', '查找联系人，方便你让它找人和记关系'),
        ('NSPhotoLibraryUsageDescription', '读取你选中的照片'),
    ]
    for _k, _v in PERMS:
        if _k not in s:
            s = s.replace(T * 4 + 'GENERATE_INFOPLIST_FILE = YES;',
                          T * 4 + 'GENERATE_INFOPLIST_FILE = YES;' + NL + T * 4 + 'INFOPLIST_KEY_' + _k + ' = "' + _v + '";')

    assert s.count('{') == s.count('}'), 'pbxproj brace mismatch'
    io.open(p, 'w', encoding='utf-8').write(s)
    out('pbxproj ok build 11')

    mp = 'FovenraApp/Models.swift'
    m = io.open(mp, encoding='utf-8').read()
    if 'var noticeTitle' not in m:
        a2 = '    var hiddenTabs: [String]? = nil'
        assert a2 in m, 'hiddenTabs anchor missing'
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
