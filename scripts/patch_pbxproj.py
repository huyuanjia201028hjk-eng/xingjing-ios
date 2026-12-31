import re, io, glob

NAME = 'Fovenra'

# ── 1. 全局改名 ──
OLD_NAMES = ['星境对话', '星境', '星辰']

for sp in sorted(glob.glob('FovenraApp/*.swift')):
    t = io.open(sp, encoding='utf-8').read()
    o = t
    for bad in OLD_NAMES:
        t = t.replace(bad, NAME)
    t = t.replace('原生 iOS 版 v1.0', '原生 iOS 版 v1.9')
    if t != o:
        io.open(sp, 'w', encoding='utf-8').write(t)
        print('renamed ->', sp)
for sp in glob.glob('FovenraApp/*.swift'):
    t = io.open(sp, encoding='utf-8').read()
    for bad in OLD_NAMES:
        assert bad not in t, 'leftover ' + bad + ' in ' + sp
print('name sweep clean')

# ── 2. 聊天界面：字号、头像、键盘 ──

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
    old_avatar = re.search(r'    private var avatar: some View \{.*?\n    \}', h, re.S)
    assert old_avatar, 'avatar block missing'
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
    h = h[:old_avatar.start()] + new_avatar + h[old_avatar.end():]

if 'scrollDismissesKeyboard' not in h:
    h = h.replace('''            .coordinateSpace(name: "scrollArea")''',
'''            .coordinateSpace(name: "scrollArea")
            .scrollDismissesKeyboard(.interactively)
            .simultaneousGesture(TapGesture().onEnded { hideKeyboard() })''')

if 'func hideKeyboard' not in h:
    h = h.rstrip() + '\n\n// 点空白处 / 下滑消息区，把键盘收起来\nfunc hideKeyboard() {\n    UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder),\n                                    to: nil, from: nil, for: nil)\n}\n'
if 'import UIKit' not in h:
    h = h.replace('import SwiftUI', 'import SwiftUI\nimport UIKit', 1)

# 2.7 公告卡：插在消息列表最顶
if 'store.noticeShown' not in h:
    anchor = '                    LazyVStack(spacing: 14) {'
    assert anchor in h, 'LazyVStack anchor missing'
    card = '\n'.join([
        anchor,
        '                        if store.noticeShown {',
        '                            NoticeCard(title: store.noticeTitle, text: store.noticeBody) {',
        '                                store.dismissNotice()',
        '                            }',
        '                        }',
    ])
    h = h.replace(anchor, card)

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
        '                    .font(.system(size: 12, weight: .bold))',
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

io.open(hp, 'w', encoding='utf-8').write(h)
print('HomeView ok, cards =', h.count('NoticeCard'))

# ── 3. 工程文件 ──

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
io.open(p, 'w', encoding='utf-8').write(s)
assert s.count('{') == s.count('}'), 'brace mismatch'
print('pbxproj ok, build 9')

# ── 4. Models.swift：远端配置字段 ──

mp = 'FovenraApp/Models.swift'
m = io.open(mp, encoding='utf-8').read()
if 'var announcement' not in m:
    a1 = '    var hiddenTabs: [String]? = nil'
    assert a1 in m
    m = m.replace(a1, '    var announcement: String? = nil\n' + a1)
if 'var noticeTitle' not in m:
    a2 = '    var announcement: String? = nil'
    assert a2 in m
    add = '\n'.join([
        '    var noticeTitle: String? = nil',
        '    var noticeBody: String? = nil',
        '    var noticeVersion: Int? = nil',
    ])
    m = m.replace(a2, add + '\n' + a2)
io.open(mp, 'w', encoding='utf-8').write(m)
print('Models ok')

# ── 5. AppStore.swift：公告状态 + 拉取 + 关闭 ──

ap = 'FovenraApp/AppStore.swift'
a = io.open(ap, encoding='utf-8').read()
if 'noticeShown' not in a:
    a1 = '    @Published var config: RemoteConfig = .fallback'
    assert a1 in a
    a = a.replace(a1, a1 + '\n' + '\n'.join([
        '',
        '    // 更新公告卡',
        '    @Published var noticeTitle: String = ""',
        '    @Published var noticeBody: String = ""',
        '    @Published var noticeShown: Bool = false',
    ]))

if 'func dismissNotice' not in a:
    a2 = '    // MARK: - 持久化'
    assert a2 in a
    fn = '\n'.join([
        '    func dismissNotice() {',
        '        noticeShown = false',
        '        UserDefaults.standard.set(config.noticeVersion ?? 0, forKey: "noticeSeen")',
        '    }',
        '',
    ])
    a = a.replace(a2, fn + a2, 1)

if 'noticeSeen' not in a:
    a3 = '            if let m = cfg.models, !m.isEmpty { self.models = m }'
    assert a3 in a
    add = '\n'.join([
        a3,
        '            if let nt = cfg.noticeTitle, let nb = cfg.noticeBody, !nt.isEmpty, !nb.isEmpty {',
        '                let nv = cfg.noticeVersion ?? 0',
        '                if nv > UserDefaults.standard.integer(forKey: "noticeSeen") {',
        '                    self.noticeTitle = nt',
        '                    self.noticeBody = nb',
        '                    self.noticeShown = true',
        '                }',
        '            }',
    ])
    a = a.replace(a3, add, 1)

a = a.replace('@Published var displayName: String = "星境对话"', '@Published var displayName: String = "%s"' % NAME)
io.open(ap, 'w', encoding='utf-8').write(a)
print('AppStore ok')
