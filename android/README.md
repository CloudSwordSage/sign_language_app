# Android 手语翻译 App — 构建和部署指南

## 项目结构

```
android/
├── app/
│   ├── build.gradle              # App 级构建配置（compileSdk 34, MediaPipe 依赖）
│   ├── proguard-rules.pro        # ProGuard 混淆规则
│   └── src/main/
│       ├── AndroidManifest.xml    # 权限声明
│       ├── assets/models/
│       │   └── gesture_recognizer.task  # MediaPipe 手势识别模型（8.3MB）
│       └── kotlin/com/signlanguage/signlanguageapp/
│           ├── MainActivity.kt              # MethodChannel 注册
│           └── GestureRecognizerHandler.kt  # MediaPipe 封装
├── build.gradle                 # 项目级构建配置
├── settings.gradle              # 项目设置
├── gradle.properties            # Gradle 属性
└── local.properties             # Flutter SDK 路径
```

## 构建要求

- **Android SDK**: compileSdk 34, minSdk 23 (Android 6.0+)
- **Java**: JDK 17+
- **Gradle**: 8.4+
- **Kotlin**: 1.7.10+

## 构建步骤

```bash
# 1. 确保 Android SDK 已安装（flutter doctor）
flutter doctor

# 2. 构建 APK
flutter build apk --release

# 3. 构建 AppBundle（用于上传 Google Play）
flutter build appbundle --release
```

## 模型文件

 模型文件已部署到 `android/app/src/main/assets/models/gesture_recognizer.task`。
 MediaPipe Tasks Vision 会在初始化时自动从 assets 加载此文件。

## 原生桥接架构

```
Flutter (Dart)                      Android (Kotlin)
┌─────────────────┐                ┌──────────────────────────────┐
│ TranslationService│──MethodChannel──▶│ MainActivity                 │
│   processFrame()  │               │   configureFlutterEngine()   │
│                   │               │                              │
│ CameraImage       │               │ GestureRecognizerHandler     │
│   (YUV420 3 planes)│──invokeMethod─▶│   recognize()                │
│                   │               │   nv21ToBitmap()             │
│                   │◀──result──────│   parseResult()              │
└─────────────────┘                └──────────────────────────────┘
```

### YUV420 帧处理

 Flutter Camera 在 Android 上输出 YUV_420_888 格式（三个 planes）：
- plane[0]: Y（亮度，全分辨率）
- plane[1]: U（色度，半分辨率）
- plane[2]: V（色度，半分辨率）

 MainActivity 的 `mergeYUVPlanesToNV21()` 方法将三个 planes 合并为
 NV21 格式（Y + 交错 VU），然后传给 MediaPipe 的 GestureRecognizer。

## 故障排除

### 模型加载失败
```
Error: Model file not found: models/gesture_recognizer.task
```
→ 确保 `android/app/src/main/assets/models/gesture_recognizer.task` 存在且完整（8.3MB）

### Gradle 构建失败
```
Could not find com.google.mediapipe:tasks-vision:0.10.18
```
→ 检查 `android/build.gradle` 中是否包含 `google()` 和 `mavenCentral()` 仓库

### GPU delegate 不支持
某些设备不支持 GPU delegate，MediaPipe 会自动回退到 CPU。
 如需强制 CPU：在 `initGestureRecognizer` 调用中传入 `delegate: 'CPU'`
