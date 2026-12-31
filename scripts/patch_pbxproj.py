import re, io, glob

NAME = 'Fovenra'

# ── 1. 全局改名：所有 Swift 源码里残留的旧品牌字全部抹干 ──
OLD_NAMES = ['星境对话', '星境', '星辰']

for sp in sorted(glob.glob('FovenraApp/*.swift')):
    t = io.open(sp, encoding='utf-8').read()
    o = t
    for bad in OLD_NAMES:
        t = t.replace(bad, NAME)
    t = t.replace('原生 iOS 版 v1.0', '原生 iOS 版 v1.7')
    if t != o:
        io.open(sp, 'w', encoding='utf-8').write(t)
        print('renamed ->', sp)

# 全工程再扫一遍，确保一个字都不剩
left = []
for sp in glob.glob('FovenraApp/*.swift'):
    t = io.open(sp, encoding='utf-8').read()
    for bad in OLD_NAMES:
        if bad in t:
            left.append(sp + ':' + bad)
assert not left, 'leftover old names: ' + str(left)
print('name sweep clean')

# ── 2. 工程文件：桌面名、版本号、图标、网络 ──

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

s = re.sub(r'CURRENT_PROJECT_VERSION = \d+;', 'CURRENT_PROJECT_VERSION = 7;', s)

if 'ASSETCATALOG_COMPILER_APPICON_NAME' not in s:
    s = s.replace('\t\t\t\tCODE_SIGN_STYLE = Automatic;',
                  '\t\t\t\tASSETCATALOG_COMPILER_APPICON_NAME = AppIcon;\n\t\t\t\tCODE_SIGN_STYLE = Automatic;')
if 'NSAllowsArbitraryLoads' not in s:
    s = s.replace('\t\t\t\tGENERATE_INFOPLIST_FILE = YES;',
                  '\t\t\t\tGENERATE_INFOPLIST_FILE = YES;\n\t\t\t\tINFOPLIST_KEY_NSAppTransportSecurity_NSAllowsArbitraryLoads = YES;')

io.open(p, 'w', encoding='utf-8').write(s)
assert s.count('{') == s.count('}'), 'brace mismatch'
assert '星境' not in s, 'pbxproj still has old name'
print('pbxproj patched, bytes =', len(s.encode('utf-8')), 'name =', NAME)

# ── 3. Models.swift：加 announcement 字段（已加过就跳过）──

mp = 'FovenraApp/Models.swift'
m = io.open(mp, encoding='utf-8').read()
if 'var announcement' not in m:
    anchor = '    var hiddenTabs: [String]? = nil'
    assert anchor in m, 'hiddenTabs anchor missing'
    m = m.replace(anchor, '    var announcement: String? = nil\n' + anchor)
    io.open(mp, 'w', encoding='utf-8').write(m)
    print('Models.swift: announcement added')
else:
    print('Models.swift: announcement already there')

# ── 4. AppStore.swift：更新公告（已加过就跳过）。注入的 Swift 串里不许有反斜杠 ──

ap = 'FovenraApp/AppStore.swift'
a = io.open(ap, encoding='utf-8').read()
if 'announcedBuild' not in a:
    anchor = '            if let m = cfg.models, !m.isEmpty { self.models = m }'
    assert anchor in a, 'models anchor missing'
    extra = [
        '',
        '            // 更新公告：远端 build 号比本地已读的大，就在对话里报一次',
        '            let seenBuild = UserDefaults.standard.integer(forKey: "announcedBuild")',
        '            if cfg.latestBuild > seenBuild, let note = cfg.announcement, !note.isEmpty {',
        '                UserDefaults.standard.set(cfg.latestBuild, forKey: "announcedBuild")',
        '                let where2 = "（更新方式：设置 → 下载最新安装包，拉下来用全能签覆盖签装，对话记录会保留。）"',
        '                self.messages.append(.init(role: .ai, text: "【更新公告】 " + note + " " + where2))',
        '            }',
    ]
    a = a.replace(anchor, anchor + '\n' + '\n'.join(extra))
    io.open(ap, 'w', encoding='utf-8').write(a)
    print('AppStore.swift: announcement hook added')
else:
    print('AppStore.swift: hook already there')
