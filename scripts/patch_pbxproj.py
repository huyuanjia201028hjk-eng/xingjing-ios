import re, io, glob

NAME = 'Fovenra'

# ── 1. 全局改名 ──
OLD_NAMES = ['星境对话', '星境', '星辰']

for sp in sorted(glob.glob('FovenraApp/*.swift')):
    t = io.open(sp, encoding='utf-8').read()
    o = t
    for bad in OLD_NAMES:
        t = t.replace(bad, NAME)
    t = t.replace('原生 iOS 版 v1.0', '原生 iOS 版 v1.8')
    if t != o:
        io.open(sp, 'w', encoding='utf-8').write(t)
        print('renamed ->', sp)

for sp in glob.glob('FovenraApp/*.swift'):
    t = io.open(sp, encoding='utf-8').read()
    for bad in OLD_NAMES:
        assert bad not in t, 'leftover ' + bad + ' in ' + sp
print('name sweep clean')

# ── 2. 聊天界面：字号放大、AI 头像换人像、点空白收键盘 ──

hp = 'FovenraApp/HomeView.swift'
h = io.open(hp, encoding='utf-8').read()
orig = h

# 2.1 AI 回复字号 14.5 -> 17，行距 5 -> 7
h = h.replace('.font(.system(size: 14.5))', '.font(.system(size: 17))')
h = h.replace('.lineSpacing(5)', '.lineSpacing(7)')

# 2.2 时间戳稍大
h = h.replace('.font(.system(size: 10.5))', '.font(.system(size: 11))')

# 2.3 输入框字号 15 -> 17（只改那一处 TextField）
h = h.replace('''                TextField(store.config.welcomePlaceholder, text: $draft, axis: .vertical)
                    .lineLimit(1...4)
                    .font(.system(size: 15))''',
'''                TextField(store.config.welcomePlaceholder, text: $draft, axis: .vertical)
                    .lineLimit(1...4)
                    .font(.system(size: 17))''')

# 2.4 AI 头像：从“蓝底首字母”换成人像圆张
old_avatar = re.search(r'    private var avatar: some View \{.*?\n    \}', h, re.S)
assert old_avatar, 'avatar block missing'
new_avatar = '''    private var avatar: some View {
        ZStack {
            Circle().fill(Color(hex: 0xE9F1FF))
            RemoteImage(name: "ava_wave_bust", contentMode: .fill)
                .frame(width: 38, height: 38)
        }
        .frame(width: 38, height: 38)
        .clipShape(Circle())
        .overlay(Circle().stroke(Theme.blue.opacity(0.16), lineWidth: 1))
    }'''
h = h[:old_avatar.start()] + new_avatar + h[old_avatar.end():]

# 2.5 键盘：下滑收起 + 点空白收起
h = h.replace('''            .coordinateSpace(name: "scrollArea")''',
'''            .coordinateSpace(name: "scrollArea")
            .scrollDismissesKeyboard(.interactively)
            .simultaneousGesture(TapGesture().onEnded { hideKeyboard() })''')

# 2.6 补 import UIKit 与 hideKeyboard（放在文件末尾）
if 'func hideKeyboard' not in h:
    h = h.rstrip() + '''

// 点空白处 / 下滑消息区，把键盘收起来
func hideKeyboard() {
    UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder),
                                    to: nil, from: nil, for: nil)
}
'''
if 'import UIKit' not in h:
    h = h.replace('import SwiftUI', 'import SwiftUI\nimport UIKit', 1)

assert h != orig, 'HomeView not changed'
io.open(hp, 'w', encoding='utf-8').write(h)
print('HomeView: font 17 / avatar photo / keyboard dismiss')

# ── 3. 工程文件：桌面名、版本号、图标、网络 ──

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

s = re.sub(r'CURRENT_PROJECT_VERSION = \d+;', 'CURRENT_PROJECT_VERSION = 8;', s)

if 'ASSETCATALOG_COMPILER_APPICON_NAME' not in s:
    s = s.replace('\t\t\t\tCODE_SIGN_STYLE = Automatic;',
                  '\t\t\t\tASSETCATALOG_COMPILER_APPICON_NAME = AppIcon;\n\t\t\t\tCODE_SIGN_STYLE = Automatic;')
if 'NSAllowsArbitraryLoads' not in s:
    s = s.replace('\t\t\t\tGENERATE_INFOPLIST_FILE = YES;',
                  '\t\t\t\tGENERATE_INFOPLIST_FILE = YES;\n\t\t\t\tINFOPLIST_KEY_NSAppTransportSecurity_NSAllowsArbitraryLoads = YES;')

io.open(p, 'w', encoding='utf-8').write(s)
assert s.count('{') == s.count('}'), 'brace mismatch'
print('pbxproj patched, build = 8, name =', NAME)

# ── 4. Models.swift：announcement 字段 ──

mp = 'FovenraApp/Models.swift'
m = io.open(mp, encoding='utf-8').read()
if 'var announcement' not in m:
    anchor = '    var hiddenTabs: [String]? = nil'
    assert anchor in m
    m = m.replace(anchor, '    var announcement: String? = nil\n' + anchor)
    io.open(mp, 'w', encoding='utf-8').write(m)
    print('Models.swift: announcement added')
else:
    print('Models.swift: announcement there')

# ── 5. AppStore.swift：更新公告 ──

ap = 'FovenraApp/AppStore.swift'
a = io.open(ap, encoding='utf-8').read()
if 'announcedBuild' not in a:
    anchor = '            if let m = cfg.models, !m.isEmpty { self.models = m }'
    assert anchor in a
    extra = [
        '',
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
    print('AppStore.swift: hook there')
