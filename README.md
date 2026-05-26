# 🎙️ 语音笔记 App

一款语音转文字 + AI 智能梳理的跨平台 App，支持 Android / iOS。

## 功能

- 🎤 **录音** — 点击录音，支持暂停/继续，实时音量波形
- 📝 **语音转文字** — 百度语音识别（免费 5万条/月）
- ✨ **AI 智能梳理** — 4种模式：通用整理 / 会议纪要 / 课堂笔记 / 采访整理
- 📄 **原文 + 梳理对照** — 三个 Tab 切换查看
- 💾 **本地存储** — SQLite 数据库，数据不上传
- 📤 **导出分享** — 复制 / 分享文本

## 技术栈

- **框架**：Flutter 3.x + Dart 3.x
- **状态管理**：Provider
- **本地存储**：sqflite (SQLite)
- **ASR**：百度语音识别 API
- **AI 梳理**：OpenRouter → nvidia/nemotron-3-super-120b-a12b:free

## 快速开始

### 1. 环境要求

- Flutter 3.x SDK
- Android Studio / Xcode（打包用）

### 2. 安装依赖

```bash
cd voice-note-app
flutter pub get
```

### 3. 配置 API Key

打开 App → 设置页，填入：

| 配置项 | 获取方式 |
|--------|----------|
| 百度 API Key | https://cloud.baidu.com/product/speech → 创建应用 |
| 百度 Secret Key | 同上 |
| OpenRouter API Key | https://openrouter.ai → 注册获取 |

### 4. 运行

```bash
flutter run
```

## 项目结构

```
lib/
├── main.dart                    # 入口
├── models/
│   └── record_item.dart         # 数据模型
├── providers/
│   ├── recording_provider.dart  # 录音状态管理
│   ├── history_provider.dart    # 历史记录管理
│   └── settings_provider.dart   # 设置管理
├── services/
│   ├── asr_service.dart         # 百度语音识别
│   ├── ai_polish_service.dart   # OpenRouter AI 梳理
│   └── database_service.dart    # SQLite 数据库
├── pages/
│   ├── home_page.dart           # 首页（录音 + 历史列表）
│   ├── record_detail_page.dart  # 详情页（原文 + 梳理对照）
│   └── settings_page.dart       # 设置页
└── widgets/
    ├── record_button.dart       # 录音按钮（脉冲动画）
    ├── waveform_painter.dart    # 音量波形动画
    └── record_list_item.dart    # 记录列表项
```

## API 说明

### 百度语音识别

- 免费额度：5万条/月
- 支持格式：pcm, wav, amr, m4a
- 采样率：16000Hz

### OpenRouter AI 梳理

- 默认模型：`nvidia/nemotron-3-super-120b-a12b:free`
- 支持 4 种梳理模式
- 免费额度：注册即有

## 注意事项

1. 首次使用需授予麦克风权限
2. 录音时长建议不超过 10 分钟（百度 API 限制）
3. AI 梳理需要网络连接
4. 所有数据存储在本地，不会上传到服务器

## License

MIT
