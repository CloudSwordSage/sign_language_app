# 手语实时翻译应用

基于 Flutter 的跨平台手语识别应用，通过摄像头实时识别手势并输出字幕与语音播报。

## 项目目标

- 提供可落地的手语辅助沟通工具
- 支持多语言手语映射（CSL / ASL / BSL）
- 优先本地处理，降低网络依赖

## 核心功能

- 实时摄像头预览与识别
- 手势识别结果字幕叠加
- 语音播报（TTS）
- 翻译历史记录与设置持久化
- 多语言手语映射切换

## 技术栈

- Flutter / Dart
- `camera`
- `google_mlkit_pose_detection`
- `google_mlkit_image_labeling`
- `flutter_tts`
- `provider`
- `shared_preferences`
- `dio`

## 目录结构

```text
sign_language_app/
├── lib/
│   ├── main.dart
│   ├── models/
│   ├── screens/
│   ├── services/
│   └── widgets/
├── assets/
│   └── models/
├── scripts/
│   ├── get_model.ps1
│   ├── get_model.bat
│   └── get_model.sh
├── android/
├── ios/
├── web/
├── pubspec.yaml
└── README.md
```

## 环境要求

- Flutter SDK: `>=3.5.0 <4.0.0`
- Dart SDK: 与 Flutter 版本匹配
- Android Studio（Android 开发）
- Xcode（iOS 开发，仅 macOS）

## 快速开始

1. 安装依赖

```bash
flutter pub get
```

2. 下载手势模型（任选一个脚本）

Windows PowerShell:

```powershell
./scripts/get_model.ps1
```

Windows CMD:

```bat
scripts\get_model.bat
```

macOS / Linux:

```bash
sh ./scripts/get_model.sh
```

模型会下载到：`assets/models/gesture_recognizer.task`

3. 运行应用

```bash
flutter run
```

## Web 相关说明

`web/` 目录中保留的是运行需要的页面与静态资源，当前主要文件：

- `sign_language_app.html`
- `sign_language_offline.html`
- `manifest.json`
- `sw.js`
- `assets/`

如需重新生成离线页面，可使用：`web/build_offline.py`。

## 常用命令

获取依赖：

```bash
flutter pub get
```

代码检查：

```bash
flutter analyze
```

运行测试：

```bash
flutter test
```

构建 Android 安装包：

```bash
flutter build apk --release
```

## 实现状态

### 已完成

- Flutter 多页面应用结构（首页 / 相机页 / 历史页 / 设置页）
- 原生 MediaPipe 手势识别桥接（Android + iOS）
- 手势关键点可视化与字幕叠加显示
- TTS 语音播报与翻译历史本地持久化
- 识别语言切换（CSL / ASL / BSL）与配置保存
- 调试开关：可在相机页实时查看分类结果与置信度

### 进行中

- 手势分类稳定性优化（相近姿态误分类、置信度波动）
- 关键点驱动的二阶段分类方案（A: 关键点检测，B: 序列分类）
- 时序模型接入评估（滑动窗口 LSTM / TCN）

### 已知限制

- 当前翻译链路以通用手势分类为基础，尚非完整手语语义翻译
- 复杂连续手语与强时序依赖场景识别能力有限
- 回退识别引擎仅用于可用性兜底，精度明显低于原生 MediaPipe



## 故障排查

模型文件缺失时，应用通常无法完成识别。请先确认：

- `assets/models/gesture_recognizer.task` 存在
- `pubspec.yaml` 中已声明 `assets/models/`
- 执行过 `flutter pub get`

## 说明

本项目用于学习与工程实践演示，涉及无障碍场景时请结合真实用户测试与合规要求进一步完善。

## 许可证

本项目使用 **GNU General Public License v3.0 (GPL-3.0)**。

- 你可以在 GPL-3.0 条款下使用、修改和分发本项目代码。
- 分发基于本项目的修改版本时，必须继续以 GPL-3.0 进行开源。
- 完整协议文本见：[LICENSE](LICENSE)

## 人员说明

- 核心: [SH-XK-CL](https://github.com/SH-XK-CL)
- 次开发/仓库管理: [CloudSwordSage](https://github.com/CloudSwordSage)
