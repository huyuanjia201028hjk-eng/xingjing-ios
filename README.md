# 星境对话 · iOS 原生版

纯 SwiftUI 单包工程，没有 WebView，没有套壳。界面 1:1 对照 `/v6` 那套设计做的。

推一次代码，GitHub Actions 自动编出一个**未签名 ipa**，你下载后用全能签自签就能装。

---

## 一、直链（每次都指向最新构建）

```
https://github.com/huyuanjia201028hjk-eng/xingjing-ios/releases/download/latest/FovenraApp.ipa
```

推一次代码 → Action 跑完 → 这个地址自动换成新包，**地址永远不变**。全能签里粘这个 URL 就能直接抓最新版。

## 二、装到手机

1. 把上面的地址粘进全能签（或浏览器下载下来，再导入全能签）
2. 选你自己的证书 → 签名 → 安装
3. 以后装了新版本，**直接覆盖安装，对话和数据都不丢**

## 三、谁能自动更新，谁不能

必须说清楚：iOS 上自己签的 App **做不到静默自动安装**。签名证书不经过 App Store，系统不允许 App 在后台替换它自己。这不是没做，是苹果不让。

能做到的是两件事：

| 改什么 | 怎么生效 | 要不要重装 |
|---|---|---|
| 状态行文案、欢迎语、系统提示词、模型清单 | 我改 `config/fovenra.json`，你重开 App | 不用 |
| 人物形象、衣服、动作图 | 我传新 png 到主站 `assets/`，重开 App | 不用 |
| 原生界面、新功能 | 我改代码 → Action 重跑 → 覆盖安装 | 要 |

图片全部走远端（`https://www.jiapainb678.xyz/assets/*.png`），App 里一张人物图都没打包，所以换衣服 / 加姿势是纯远端的事，装一次就够。

## 四、填模型 Key

App 里 → 左上角点按钮 → 模型 → 选一个 → 粘 Key → 保存。

Key 只存手机本地（UserDefaults），请求从手机直连厂商，不过任何中间服务器。

预置 8 个：GPT-4o mini / GPT-4o / DeepSeek V3 / DeepSeek R1 / Kimi 8k / Qwen 2.5 72B / Claude Sonnet 4 / Gemini 2.0 Flash。

三家协议都实现了流式：OpenAI 兼容（OpenAI、DeepSeek、Moonshot、SiliconFlow 通用）、Anthropic、Gemini。

## 五、改 Bundle ID / 应用名

- Bundle ID：`project.pbxproj` 里的 `PRODUCT_BUNDLE_IDENTIFIER`（当前 `com.fovenra.app`）
- 应用名：`INFOPLIST_KEY_CFBundleDisplayName`

自签一般不用改，撞了再改。

## 六、目录

```
.
├── .github/workflows/build.yml   推上去自动编译 + 发 latest release
├── FovenraApp.xcodeproj/         Xcode 直接打开
└── FovenraApp/
    ├── FovenraApp.swift          入口
    ├── Theme.swift               设计令牌、顶栏两个圆形按钮、星形
    ├── RemoteImage.swift         远端图加载 + 缓存
    ├── Models.swift              消息 / 衣服 / 模型 / 远端配置
    ├── AppStore.swift            状态、发送、持久化
    ├── ChatEngine.swift          多模型流式
    ├── HomeView.swift            圆窗 + 消息流 + 输入条（滚动缩放）
    ├── DrawerView.swift          抽屉
    ├── ProfileView.swift         它的档案：改名 / 牌堆换衣
    └── SettingsView.swift        模型与密钥 / 热更新 / 清空
```

## 七、还没做的

- App 图标（Assets 里只有空目录，编译不报错但装上没图标）
- 云电脑实时画面（设计稿那张「8 帧/秒」的卡）
- 语音条只渲染，没接录音和 TTS
- 抽屉里云电脑 / 任务 / 记忆 / 文件 四个入口是空壳
- 衣服只有 8 套，每套只有一个动作

按你说的，装好之后一条条往上加。
