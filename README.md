<div align="center">
  <img src="https://cdn.jsdelivr.net/gh/ssmhdssmhd/MXLOGO@main/moxi/web-logo.png" width="180" alt="沫兮听书" />
  <h1>沫兮听书</h1>
  <p>把本地 TXT / PDF 变成一段可以闭眼听完的时光</p>

  <p>
    <img alt="version" src="https://img.shields.io/badge/version-v.0.0.1-A78BFA?style=flat-square" />
    <img alt="flutter" src="https://img.shields.io/badge/Flutter-3.50.1-54C5F8?style=flat-square&logo=flutter" />
    <img alt="android" src="https://img.shields.io/badge/Android-7.0%2B-3DDC84?style=flat-square&logo=android" />
    <img alt="license" src="https://img.shields.io/badge/license-MIT-F472B6?style=flat-square" />
  </p>
</div>

> **当前版本：v.0.0.1（2026-11-27）**
>
> 📦 下载 APK：[Releases](https://github.com/ssmhdssmhd/MoXiTingShu/releases) ｜ [Actions 构建产物](https://github.com/ssmhdssmhd/MoXiTingShu/actions)
>
> v.0.0.1 直链：[MoXiTingShu.v.0.0.1.202611270303.apk](https://github.com/ssmhdssmhd/MoXiTingShu/releases/download/v.0.0.1/MoXiTingShu.v.0.0.1.202611270303.apk)（约 56 MB，arm64-v8a / armeabi-v7a / x86_64 通用包）
>
> SHA-256：`514c999e7f7e285f3a679ab35300cf6ca601c6d43398aac0fd9c6c0a1b02bea4`
>
> 版本更新见 [CHANGELOG.md](CHANGELOG.md)。

---

## 一、这是什么

**沫兮听书**是一款 Android 本地听书应用。它不提供书城，也不上传你的任何文件：你把自己手里的 TXT 或 PDF 交给它，它会自动分章、排版，并用系统里的中文语音引擎，一句一句读给你听。

整体界面采用**玻璃拟态（Glassmorphism）**：极光在深夜里缓慢流动，半透明的玻璃卡片悬浮其上，文字与声音都被包裹在柔和的边界里。

## 二、功能特性

| 能力 | 说明 |
| --- | --- |
| 玻璃拟态 UI | 极光渐变背景、毛玻璃卡片、渐变高光与轻量动效 |
| 本地导入 | 支持 TXT（UTF-8 / GBK / GB18030）与 PDF 文字层 |
| 自动分章 | 识别「第X章」「§1」等标题；无标题时按篇幅智能切分 |
| 真人级朗读 | 调用系统中文 TTS，逐句朗读，自动跨段、跨章续读 |
| 朗读控制 | 播放 / 暂停、上一句 / 下一句、切章、语速、音色 |
| 定时关闭 | 15 / 30 / 60 分钟，到点自动暂停 |
| 沉浸阅读 | 字号调节、深色 / 浅色 / 羊皮纸主题、当前段落玻璃高光 |
| 进度记忆 | 按段落保存阅读与朗读进度，下次自动续读 |
| 数据本地 | 书籍、进度、设置全部保存在本机，无账号、无上传 |
| 固定签名 | 所有版本同一签名，后续版本可直接覆盖安装 |

## 三、下载与安装

1. 打开 [Releases](https://github.com/ssmhdssmhd/MoXiTingShu/releases)，下载最新 APK；
   也可以进入 [Actions](https://github.com/ssmhdssmhd/MoXiTingShu/actions)，选择最新一次成功的构建，在页面底部下载 `MoXiTingShu.APK` 压缩包并解压。
2. 允许浏览器 / 文件管理器「安装未知来源应用」。
3. 安装后首次打开会自动放入一本《听书指南》示例书，可直接试听。

**签名信息（固定）**

| 项目 | 值 |
| --- | --- |
| 包名 | `com.moxi.tingshu` |
| 签名别名 | `moxi` |
| 证书 SHA-256 | `DB:1B:86:3C:97:54:40:08:F4:D9:57:7F:49:1D:C8:1D:50:31:46:B1:B1:81:0C:AC:B8:A7:39:EB:BD:B7:87:0F` |
| 签名有效期 | 10000 天 |

> 仓库内已提交固定签名文件与 `key.properties`，仅供本项目 CI 出包使用，确保每次升级不会出现「签名冲突」。请勿用于其他应用。

## 四、使用指南

### 导入书籍

- 点击书架右下角「导入文件」，选择 TXT 或 PDF。
- TXT 会自动识别 UTF-8 / GBK 编码；PDF 需要包含可复制的文字层。
- 大文件（如上千页 PDF）解析需要一点时间，请保持应用在前台。

### 开始朗读

- 打开书 → 点击顶部或底部的播放按钮。
- 朗读时当前段落会泛起玻璃高光，页面自动跟随滚动。
- 点击屏幕中间可以隐藏 / 显示上下工具栏；隐藏后底部会保留一个迷你播放器。

### 调整朗读

- 底部「调节」按钮 → 语速、音色、定时关闭。
- 如果系统里安装了多个中文语音包，可在「朗读音色」中挑选。
- 返回书架不会中断朗读；打开另一本书会切换到新书。

### 阅读设置

- 字号、阅读主题（深色 / 浅色 / 羊皮纸）会即时生效并记忆。
- 长按书架中的书，可以「继续阅读 / 从头开始 / 从书架删除」。

## 五、支持的文件

| 格式 | 支持情况 | 说明 |
| --- | --- | --- |
| `.txt` | ✅ | UTF-8（含 BOM）、GBK、GB18030 |
| `.pdf` | ✅（文字层） | 使用 Syncfusion PDF 提取文本；扫描版图片 PDF 暂不支持 OCR |
| `.epub` | 🚧 规划中 | 计划在后续版本加入 |

## 六、技术栈

- **Flutter 3.50.1 / Dart 3.14**，Material UI 3
- `material_ui`：Material 组件
- `flutter_tts`：系统 TTS 朗读
- `syncfusion_flutter_pdf`：PDF 文字提取（纯 Dart，在 isolate 中执行）
- `file_picker`：系统文件选择（SAF，无需存储权限）
- `charset_converter`：GBK / GB18030 解码
- `provider` / `shared_preferences` / `path_provider`：状态与本地存储

## 七、本地构建与云编译

### 本地构建

```bash
flutter pub get
flutter analyze
flutter test
flutter build apk --release
```

产物：`build/app/outputs/flutter-apk/app-release.apk`

环境：Flutter `3.50.1`、JDK `17`、Android SDK（compileSdk 由 Flutter 决定）。

### GitHub Actions 云编译

推送到 `main` 或手动触发 **Build APK** 工作流即可自动：

1. `flutter pub get`
2. `flutter analyze`
3. `flutter test`
4. `flutter build apk --release`
5. 重命名为 `MoXiTingShu.v.版本号.时间.apk`，上传到 Actions Artifact
6. 如果推送的是 `v*` 标签，会自动创建 Release 并附上 APK

## 八、目录结构

```
MoXiTingShu/
├── android/                     # Android 工程（固定签名、图标、启动图）
├── assets/
│   ├── images/app_icon.png      # 应用内品牌图（来自 MXLOGO）
│   └── sample/demo.txt          # 内置示例书
├── lib/
│   ├── main.dart                # 初始化与依赖注入
│   ├── app.dart                 # MaterialApp / Provider
│   ├── models/book.dart         # Book / Chapter / 进度模型
│   ├── services/
│   │   ├── book_parser.dart     # TXT / PDF 解析、分段分章
│   │   ├── book_repository.dart # 本地持久化
│   │   └── tts_controller.dart  # 朗读状态机
│   ├── state/library_controller.dart
│   ├── screens/                 # 书架、阅读页
│   ├── widgets/                 # 书封、弹层
│   └── theme/                   # 配色、玻璃组件
├── test/                        # 解析与断句测试
├── .github/workflows/build.yml  # 云编译
├── CHANGELOG.md
└── README.md
```

## 九、隐私

- 不申请存储、相册、定位等敏感权限；文件通过系统选择器读取，不扫描相册与存储。
- 书籍正文保存在应用私有目录，卸载应用即删除。
- 不包含任何统计、广告、账号或云端同步 SDK。

## 十、常见问题

**Q：点击播放没有声音？**
A：请确认系统「文字转语音（TTS）」引擎已安装并启用，且至少有一个中文语音包。部分机型需在「设置 → 无障碍 → 文字转语音」中下载中文语音数据。

**Q：PDF 导入后没有文字？**
A：当前仅支持带文字层的 PDF。扫描版 / 图片版 PDF 需要 OCR，暂未支持。

**Q：分章不准确？**
A：应用会识别常见章节标题；识别不到时会按约 5000 字切分。你可以在目录中直接跳转。

**Q：朗读声音不够像真人？**
A：朗读使用设备自带的系统语音引擎，自然度取决于已安装的中文语音包。建议在系统设置中安装高质量中文语音数据；后续版本计划加入在线真人音色。

**Q：APK 为什么比较大？**
A：Release 使用通用包，同时包含 arm64-v8a、armeabi-v7a、x86_64 三种架构，约 56 MB。后续版本会提供按架构拆分的小体积包。

**Q：朗读到一半退出会丢进度吗？**
A：不会。阅读与朗读进度按段落保存在本机，重新打开会自动续读。

## 十一、版本规范

版本号采用三段式，第三位从 `v.0.0.1` 递增到 `v.0.0.99` 后进位为 `v.0.1.0`，以此类推。

## 十二、致谢与声明

- Logo 与品牌素材来自 [MXLOGO](https://github.com/ssmhdssmhd/MXLOGO)（射手沫蝴蝶 / 沫兮）。
- 本项目仅用于个人本地阅读与学习，请勿用于传播侵权内容；导入书籍的版权归原作者与出版方所有。
- 使用系统 TTS 朗读，音色与自然度取决于设备已安装的语音引擎。

---

<div align="center">
  <sub>沫兮听书 · 让文字开口说话</sub>
</div>
