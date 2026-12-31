import re, io

# ── 1. 工程文件：桌面名、版本号、图标、网络、注入公告字段 ──

p = 'FovenraApp.xcodeproj/project.pbxproj'
s = io.open(p, encoding='utf-8').read()

NAME = 'Fovenra'

s = re.sub(r'INFOPLIST_KEY_CFBundleDisplayName = "[^"]*";',
           'INFOPLIST_KEY_CFBundleDisplayName = "%s";' % NAME, s)
if 'INFOPLIST_KEY_CFBundleName' not in s:
    s = s.replace('INFOPLIST_KEY_CFBundleDisplayName = "%s";' % NAME,
                  'INFOPLIST_KEY_CFBundleName = "%s";\n\t\t\t\tINFOPLIST_KEY_CFBundleDisplayName = "%s";' % (NAME, NAME))
else:
    s = re.sub(r'INFOPLIST_KEY_CFBundleName = "[^"]*";',
               'INFOPLIST_KEY_CFBundleName = "%s";' % NAME, s)

# 版本号跟着 config 的 latestBuild 走
s = re.sub(r'CURRENT_PROJECT_VERSION = \d+;', 'CURRENT_PROJECT_VERSION = 6;', s)
s = re.sub(r'MARKETING_VERSION = [^;]*;', 'MARKETING_VERSION = 1.6;', s)

if 'ASSETCATALOG_COMPILER_APPICON_NAME' not in s:
    s = s.replace('\t\t\t\tCODE_SIGN_STYLE = Automatic;',
                  '\t\t\t\tASSETCATALOG_COMPILER_APPICON_NAME = AppIcon;\n\t\t\t\tCODE_SIGN_STYLE = Automatic;')
if 'NSAllowsArbitraryLoads' not in s:
    s = s.replace('\t\t\t\tGENERATE_INFOPLIST_FILE = YES;',
                  '\t\t\t\tGENERATE_INFOPLIST_FILE = YES;\n\t\t\t\tINFOPLIST_KEY_NSAppTransportSecurity_NSAllowsArbitraryLoads = YES;')

io.open(p, 'w', encoding='utf-8').write(s)
assert s.count('{') == s.count('}'), 'brace mismatch'
print('pbxproj patched, bytes =', len(s.encode('utf-8')), 'name =', NAME)

# ── 2. Models.swift：给远端配置加 announcement 字段（否则 JSON 里不会解出来）──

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

# ── 3. AppStore.swift：拉到新 build 时，在对话里插一条更新公告 ──

ap = 'FovenraApp/AppStore.swift'
a = io.open(ap, encoding='utf-8').read()
if 'announcedBuild' not in a:
    anchor = '            if let m = cfg.models, !m.isEmpty { self.models = m }'
    assert anchor in a, 'models anchor missing'
    block = anchor + '''
            // 更新公告：远端 build 号比本地已读的大，就在对话里报一次，并说清去哪更新
            let seenBuild = UserDefaults.standard.integer(forKey: "announcedBuild")
            if cfg.latestBuild > seenBuild, let note = cfg.announcement, !note.isEmpty {
                UserDefaults.standard.set(cfg.latestBuild, forKey: "announcedBuild")
                let tail = "\n\n更新方式：设置 → 下载最新安装包，拉下来用全能签覆盖签装（对话记录会保留）。"
                self.messages.append(.init(role: .ai, text: "〔更新公告〕\n" + note + tail))
            }'''
    a = a.replace(anchor, block)
    io.open(ap, 'w', encoding='utf-8').write(a)
    print('AppStore.swift: announcement hook added')
else:
    print('AppStore.swift: hook already there')
