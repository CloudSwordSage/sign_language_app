# iOS 手语翻译 App — 构建和部署指南

## 模型文件部署

 gesture_recognizer.task 模型文件需要手动添加到 Xcode 项目中：

 1. 在 Finder 中将 `gesture_recognizer.task` 文件拖入 Xcode 的 Runner 项目
 2. 在弹出的对话框中选择 "Copy items if needed"
 3. 确保在 Runner target 的 "Build Phases" → "Copy Bundle Resources" 中包含该文件
 4. 或者将其放在 `ios/Runner/` 目录下，Xcode 会自动包含

## MediaPipeBridge 集成

 项目中的 `ios/Runner/MediaPipeBridge/` 包含自定义的原生桥接代码：
 - `AppDelegate.swift` — 注册 MethodChannel
 - `GestureRecognizerHandler.swift` — MediaPipe 封装

 **重要：** 实际部署时需要：
 1. 在 Xcode 中创建 `MediaPipeBridge` group（如果不存在）
 2. 将上述两个 Swift 文件添加到 Runner target
 3. 确保 `AppDelegate.swift` 的 `@main` 标记生效（替代默认的 AppDelegate）

## 构建步骤

```bash
# 1. 确保 Flutter SDK 已安装
flutter doctor

# 2. 获取依赖
cd ios && pod install && cd ..

# 3. 打开 Xcode 构建
open ios/Runner.xcworkspace

# 4. 在 Xcode 中：
#    - 添加 gesture_recognizer.task 到 Bundle Resources
#    - 添加 MediaPipeBridge/*.swift 文件到 Compile Sources
#    - 设置 Signing Team
#    - Build & Run
```

## Podfile 配置

 项目已配置 MediaPipeTasksVision 0.10.18 依赖。
 运行 `pod install` 后会自动下载。

 如果遇到 Pod 版本冲突，尝试：
```bash
cd ios
pod repo update
pod install --repo-update
```
