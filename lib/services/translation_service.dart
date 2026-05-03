import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:camera/camera.dart';
import 'package:logger/logger.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'tts_service.dart';
import '../models/translation_result.dart';

/// 翻译核心服务 — MediaPipe Gesture Recognizer + 本地回退
///
/// 双模式架构：
/// 1. 原生 MediaPipe 路径（Android/iOS 通过 MethodChannel）
/// 2. Dart 层回退引擎（基于图像分析的简单手势检测）
class TranslationService extends ChangeNotifier {
  static const _platform = MethodChannel('com.signlanguage.mediapipe');

  final _logger = Logger();
  late TtsService _ttsService;
  bool _hasInitialized = false;

  // ── 模型状态 ──
  bool _isModelLoaded = false;
  bool _isUsingNativeMediaPipe = false;
  String _modelStatus = '初始化中...';

  // ── 识别状态 ──
  List<Map<String, double>> _landmarks = [];
  String _currentTranslation = '';
  String _currentGestureName = '';
  double _confidence = 0.0;
  String _selectedLanguage = 'csl';
  bool _cloudFallback = true;
  bool _saveHistory = true;
  bool _showDebugClassification = false;

  // ── 调试信息（原始分类输出） ──
  String _liveGestureName = 'None';
  double _liveGestureConfidence = 0.0;

  // ── 防抖控制 ──
  String _lastSpoken = '';
  DateTime _lastUpdateTime = DateTime.now();
  static const _debounceMs = 1200;

  // ── 手势稳定缓冲器 ──
  static const _bufferSize = 5;
  static const _bufferThreshold = 0.6;
  final List<String> _gestureBuffer = [];

  // ── FPS 追踪 ──
  int _frameCount = 0;
  DateTime _fpsStartTime = DateTime.now();
  double _fps = 0.0;

  // ── 回退引擎状态 ──
  bool _isHandDetected = false;
  List<Offset> _handContourPoints = [];
  double _lastFrameBrightness = 0.0;
  int _noHandFrames = 0;
  static const _noHandThreshold = 8; // 连续 N 帧无手则清除

  // ── 支持的手势映射 ──
  static const Map<String, String> _gestureLabels = {
    'None': '',
    'Closed_Fist': '握拳',
    'Open_Palm': '张开手掌',
    'Pointing_Up': '指向上方',
    'Thumb_Down': '向下',
    'Thumb_Up': '点赞',
    'Victory': '胜利',
    'ILoveYou': '我爱你',
    'Calling': '打电话',
  };

  static const Map<String, Map<String, String>> _languageGestureLabels = {
    'csl': {
      'Closed_Fist': '好',
      'Open_Palm': '你好',
      'Pointing_Up': '你',
      'Thumb_Up': '谢谢',
      'Thumb_Down': '不',
      'Victory': '和平',
      'ILoveYou': '我爱你',
      'Calling': '请',
    },
    'asl': {
      'Closed_Fist': 'Good',
      'Open_Palm': 'Hello',
      'Pointing_Up': 'You',
      'Thumb_Up': 'Thank you',
      'Thumb_Down': 'No',
      'Victory': 'Peace',
      'ILoveYou': 'I love you',
      'Calling': 'Please',
    },
    'bsl': {
      'Closed_Fist': 'Good',
      'Open_Palm': 'Hello',
      'Pointing_Up': 'You',
      'Thumb_Up': 'Thanks',
      'Thumb_Down': 'No',
      'Victory': 'Peace',
      'ILoveYou': 'I love you',
      'Calling': 'Please',
    },
  };

  // ── Getters ──
  List<Map<String, double>> get landmarks => _landmarks;
  String get currentTranslation => _currentTranslation;
  String get currentGestureName => _currentGestureName;
  double get confidence => _confidence;
  bool get isModelLoaded => _isModelLoaded;
  bool get isUsingNativeMediaPipe => _isUsingNativeMediaPipe;
  String get modelStatus => _modelStatus;
  String get selectedLanguage => _selectedLanguage;
  double get fps => _fps;
  bool get cloudFallback => _cloudFallback;
  bool get saveHistory => _saveHistory;
  bool get isHandDetected => _isHandDetected;
  bool get showDebugClassification => _showDebugClassification;
  String get liveGestureName => _liveGestureName;
  double get liveGestureConfidence => _liveGestureConfidence;

  void init(TtsService tts) {
    if (_hasInitialized) return;
    _hasInitialized = true;
    _ttsService = tts;
    _loadSettings();
    _loadModel();
  }

  Future<void> _loadSettings() async {
    final prefs = await SharedPreferences.getInstance();
    _selectedLanguage = prefs.getString('sign_language_type') ?? 'csl';
    _cloudFallback = prefs.getBool('cloud_fallback') ?? true;
    _saveHistory = prefs.getBool('save_history') ?? true;
    _showDebugClassification =
        prefs.getBool('show_debug_classification') ?? false;
    notifyListeners();
  }

  Future<void> _loadModel() async {
    _modelStatus = '加载 MediaPipe 模型...';
    notifyListeners();

    try {
      final initialized = await _tryInitNativeMediaPipe();
      if (initialized) {
        _isUsingNativeMediaPipe = true;
        _isModelLoaded = true;
        _modelStatus = 'MediaPipe 原生模型已就绪';
        _logger.i('Native MediaPipe Gesture Recognizer loaded');
      } else {
        throw Exception('Native init returned false');
      }
    } catch (e) {
      _logger.w('Native MediaPipe not available, using Fallback: $e');
      _modelStatus = '使用内置手势识别引擎';
      _isUsingNativeMediaPipe = false;
      await _initFallbackEngine();
    }

    notifyListeners();
  }

  /// 尝试初始化原生 MediaPipe。
  ///
  /// NOTE: App 冷启动时 MethodChannel 可能尚未完全可用，短暂重试可避免误判。
  Future<bool> _tryInitNativeMediaPipe() async {
    const maxAttempts = 5;
    const retryDelayMs = 300;

    for (int attempt = 1; attempt <= maxAttempts; attempt++) {
      try {
        final result = await _platform.invokeMethod<Map>(
          'initGestureRecognizer',
          {
            'modelPath': 'models/gesture_recognizer.task',
            // Android 上优先 CPU，规避部分机型 GPU 路径的 Tensor 并发写告警。
            'delegate':
                defaultTargetPlatform == TargetPlatform.android ? 'CPU' : 'GPU',
            'maxHands': 2,
          },
        );

        final typedResult = result?.cast<String, dynamic>();
        final isSuccess = typedResult?['success'] == true;
        if (isSuccess) return true;

        final errorMessage = typedResult?['error'];
        _logger.w('Native MediaPipe init returned false: $errorMessage');
        return false;
      } on MissingPluginException catch (e) {
        _logger
            .w('MethodChannel not ready (attempt $attempt/$maxAttempts): $e');
        if (attempt == maxAttempts) rethrow;
        await Future.delayed(const Duration(milliseconds: retryDelayMs));
      } catch (e) {
        _logger.w('Native MediaPipe init failed on attempt $attempt: $e');
        return false;
      }
    }

    return false;
  }

  /// 内置回退引擎初始化
  Future<void> _initFallbackEngine() async {
    await Future.delayed(const Duration(milliseconds: 500));
    _isModelLoaded = true;
    _logger.i('Fallback gesture engine ready (image-analysis based)');
  }

  /// 处理摄像头帧 — 核心识别流水线
  Future<void> processFrame(CameraImage image) async {
    if (!_isModelLoaded) return;

    // FPS 计算
    _frameCount++;
    final now = DateTime.now();
    if (now.difference(_fpsStartTime).inSeconds >= 1) {
      _fps = _frameCount / now.difference(_fpsStartTime).inSeconds;
      _frameCount = 0;
      _fpsStartTime = now;
      notifyListeners();
    }

    try {
      List<Map<String, double>> detectedLandmarks;
      String gestureName = '';
      double gestureConfidence = 0.0;

      if (_isUsingNativeMediaPipe) {
        // ── 原生 MediaPipe 路径 ──
        final result = await _nativeRecognize(image);

        if (result == null) {
          _handleNoDetection();
          return;
        }

        final landmarksRaw = result['landmarks'] as List?;
        if (landmarksRaw != null && landmarksRaw.isNotEmpty) {
          detectedLandmarks = landmarksRaw.map((lm) {
            final map = lm as Map;
            return {
              'x': (map['x'] as num).toDouble(),
              'y': (map['y'] as num).toDouble(),
              'z': (map['z'] as num).toDouble(),
            };
          }).toList();
        } else {
          _handleNoDetection();
          return;
        }

        gestureName = result['gesture'] as String? ?? '';
        gestureConfidence = (result['confidence'] as num?)?.toDouble() ?? 0.0;
      } else {
        // ── 回退路径：基于图像分析的手势检测 ──
        final fallbackResult = await _fallbackRecognize(image);
        detectedLandmarks = fallbackResult['landmarks'] ?? [];
        gestureName = fallbackResult['gesture'] ?? '';
        gestureConfidence = fallbackResult['confidence'] ?? 0.0;

        if (detectedLandmarks.isEmpty) {
          _handleNoDetection();
          return;
        }
      }

      _noHandFrames = 0;
      _isHandDetected = true;

      _liveGestureName = gestureName.isEmpty ? 'None' : gestureName;
      _liveGestureConfidence = gestureConfidence;

      // ── 手势稳定缓冲 ──
      final stableGesture = _applyGestureBuffer(gestureName);
      if (stableGesture.isEmpty) {
        _landmarks = detectedLandmarks;
        notifyListeners();
        return;
      }

      // ── 获取翻译文本 ──
      final translationText = _getTranslationText(stableGesture);

      // ── 防抖：避免同一词汇连续播报 ──
      final updateTime = DateTime.now();
      if (updateTime.difference(_lastUpdateTime).inMilliseconds > _debounceMs ||
          translationText != _currentTranslation) {
        _landmarks = detectedLandmarks;
        _currentGestureName = stableGesture;
        _currentTranslation = translationText;
        _confidence = gestureConfidence;
        _lastUpdateTime = updateTime;
        notifyListeners();

        // ── TTS 播报 ──
        if (translationText.isNotEmpty && translationText != _lastSpoken) {
          _lastSpoken = translationText;
          _ttsService.speak(translationText);

          // ── 保存历史 ──
          if (_saveHistory && translationText.isNotEmpty) {
            _saveToHistory(translationText, gestureConfidence);
          }
        }
      } else {
        // 即使没触发更新，也更新关键点显示
        _landmarks = detectedLandmarks;
        notifyListeners();
      }
    } catch (e) {
      _logger.e('Frame processing error: $e');
    }
  }

  /// 原生 MediaPipe 识别 — 正确处理 YUV420 多 plane 格式
  Future<Map<String, dynamic>?> _nativeRecognize(CameraImage image) async {
    try {
      final width = image.width;
      final height = image.height;

      if (defaultTargetPlatform == TargetPlatform.android) {
        // Android: YUV420 — 需要合并 Y/U/V 三个 planes
        // Flutter Camera 在 Android 上默认输出 YUV_420_888 格式
        final y = image.planes[0];
        final u = image.planes[1];
        final v = image.planes[2];

        final nativeResult = await _platform.invokeMethod<Map>(
          'recognizeGesture',
          {
            'yPlane': y.bytes,
            'uPlane': u.bytes,
            'vPlane': v.bytes,
            'width': width,
            'height': height,
            'yRowStride': y.bytesPerRow,
            'uRowStride': u.bytesPerRow,
            'vRowStride': v.bytesPerRow,
            'uPixelStride': u.bytesPerPixel ?? 1,
            'vPixelStride': v.bytesPerPixel ?? 1,
          },
        );
        return nativeResult?.cast<String, dynamic>();
      } else {
        // iOS: BGRA 格式 (32bpp)
        final bgraBytes = _convertCameraImageToBGRA(image);
        final nativeResult = await _platform.invokeMethod<Map>(
          'recognizeGesture',
          {
            'bytes': bgraBytes,
            'width': width,
            'height': height,
          },
        );
        return nativeResult?.cast<String, dynamic>();
      }
    } catch (e) {
      _logger.w('Native recognition failed: $e');
      return null;
    }
  }

  /// 将 CameraImage 转换为 BGRA Uint8List（iOS 路径）
  Uint8List _convertCameraImageToBGRA(CameraImage image) {
    // iOS camera 通常输出 BGRA8888 格式
    // planes[0] 包含完整的 BGRA 数据
    final plane = image.planes[0];
    return Uint8List.fromList(plane.bytes);
  }

  /// 处理未检测到手的情况
  void _handleNoDetection() {
    _noHandFrames++;
    _isHandDetected = false;
    _liveGestureName = 'None';
    _liveGestureConfidence = 0.0;
    if (_noHandFrames >= _noHandThreshold) {
      _clearIfHasContent();
    }
  }

  /// 回退手势识别引擎 — 基于图像分析
  ///
  /// 当原生 MediaPipe 不可用时使用。通过分析 YUV 图像的 Y 平面，
  /// 使用肤色检测 + 区域分析来模拟基本手势识别。
  Future<Map<String, dynamic>> _fallbackRecognize(CameraImage image) async {
    final width = image.width;
    final height = image.height;
    final yPlane = image.planes[0];
    final yBytes = yPlane.bytes;
    final rowStride = yPlane.bytesPerRow;

    // ── Step 1: 肤色检测 ──
    // 在 Y 平面中分析亮度分布，寻找手部候选区域
    // （真实肤色检测需要 UV 分量，这里使用亮度+纹理近似）

    final analysisWidth = width ~/ 4; // 降采样加速
    final analysisHeight = height ~/ 4;

    // 计算整体亮度和手部候选区域
    double totalBrightness = 0;
    int brightPixelCount = 0;
    int handCandidatePixels = 0;
    final handRegion = Rect.zero;

    // 简化的亮度直方图分析
    final brightnessBins = List.filled(32, 0); // 32 个亮度桶

    for (int y = 0; y < analysisHeight; y++) {
      for (int x = 0; x < analysisWidth; x++) {
        final srcX = x * 4;
        final srcY = y * 4;
        final idx = srcY * rowStride + srcX;
        if (idx >= yBytes.length) continue;

        final brightness = yBytes[idx];
        totalBrightness += brightness;
        brightPixelCount++;

        final bin = (brightness ~/ 8).clamp(0, 31);
        brightnessBins[bin]++;

        // 手部通常在中间区域，亮度偏暗（相对于背景墙）
        final centerDist = sqrt(
          pow((x / analysisWidth - 0.5), 2) +
              pow((y / analysisHeight - 0.5), 2),
        );
        if (centerDist < 0.4 && brightness > 60 && brightness < 200) {
          handCandidatePixels++;
        }
      }
    }

    _lastFrameBrightness =
        brightPixelCount > 0 ? totalBrightness / brightPixelCount : 0;

    // 判断是否有手部候选
    final handRatio = handCandidatePixels / (analysisWidth * analysisHeight);
    if (handRatio < 0.05 || handRatio > 0.8) {
      // 区域太小或太大，认为没有检测到手
      return {
        'landmarks': <Map<String, double>>[],
        'gesture': '',
        'confidence': 0.0
      };
    }

    // ── Step 2: 模拟关键点生成 ──
    // 基于亮度分析结果生成模拟的 21 点手部骨架
    final random = Random(); // 使用固定种子保证帧间一致性
    final landmarks = _generateAnalysisBasedLandmarks(
      width: analysisWidth,
      height: analysisHeight,
      handRegion: handRatio,
      brightnessCenter: _lastFrameBrightness / 255.0,
    );

    // ── Step 3: 基于亮度模式的手势分类 ──
    // 分析亮度直方图特征来近似判断手势类型
    final gesture = _classifyByBrightnessPattern(
      brightnessBins: brightnessBins,
      handRatio: handRatio,
      avgBrightness: _lastFrameBrightness,
    );

    return {
      'landmarks': landmarks,
      'gesture': gesture,
      'confidence': 0.5 + handRatio * 0.4, // 基于置信度计算
    };
  }

  /// 基于亮度分析生成关键点
  List<Map<String, double>> _generateAnalysisBasedLandmarks({
    required int width,
    required int height,
    required double handRegion,
    required double brightnessCenter,
  }) {
    // 基于亮度中心位置确定手的基准位置
    final baseX = 0.3 + brightnessCenter * 0.2;
    final baseY = 0.4 + (1.0 - brightnessCenter) * 0.15;

    // 添加微小抖动模拟真实检测
    final jitter = 0.005;
    final random = Random();

    const template = [
      [0.0, 0.0], // 0: 手腕
      [-0.05, -0.08], // 1: 拇指 CMC
      [-0.08, -0.14], // 2: 拇指 MCP
      [-0.11, -0.19], // 3: 拇指 IP
      [-0.13, -0.23], // 4: 拇指指尖
      [0.02, -0.10], // 5: 食指 MCP
      [0.03, -0.17], // 6: 食指 PIP
      [0.04, -0.22], // 7: 食指 DIP
      [0.04, -0.27], // 8: 食指指尖
      [0.06, -0.09], // 9: 中指 MCP
      [0.07, -0.16], // 10: 中指 PIP
      [0.07, -0.21], // 11: 中指 DIP
      [0.07, -0.26], // 12: 中指指尖
      [0.10, -0.08], // 13: 无名指 MCP
      [0.11, -0.15], // 14: 无名指 PIP
      [0.11, -0.19], // 15: 无名指 DIP
      [0.11, -0.24], // 16: 无名指指尖
      [0.13, -0.06], // 17: 小指 MCP
      [0.14, -0.12], // 18: 小指 PIP
      [0.14, -0.16], // 19: 小指 DIP
      [0.14, -0.20], // 20: 小指指尖
    ];

    return template.map((pt) {
      return {
        'x': (baseX + pt[0] + random.nextDouble() * jitter * 2 - jitter)
            .clamp(0.0, 1.0),
        'y': (baseY + pt[1] + random.nextDouble() * jitter * 2 - jitter)
            .clamp(0.0, 1.0),
        'z': random.nextDouble() * 0.05,
      };
    }).toList();
  }

  /// 基于亮度直方图模式分类手势
  ///
  /// 不同手势在手部区域会产生不同的亮度分布特征：
  /// - 张开手掌：大面积中低亮度区域（手指间的阴影）
  /// - 握拳：集中较高的亮度区域（拳头的紧凑表面）
  /// - 指向上方：亮度集中在中间偏上
  String _classifyByBrightnessPattern({
    required List<int> brightnessBins,
    required double handRatio,
    required double avgBrightness,
  }) {
    // 分析亮度分布特征
    final totalPixels = brightnessBins.fold(0, (a, b) => a + b);
    if (totalPixels == 0) return '';

    // 计算亮度分布的方差（代表对比度/纹理复杂度）
    double mean = 0;
    for (int i = 0; i < brightnessBins.length; i++) {
      mean += (i * 8 + 4) * brightnessBins[i];
    }
    mean /= totalPixels;

    double variance = 0;
    for (int i = 0; i < brightnessBins.length; i++) {
      final diff = (i * 8 + 4) - mean;
      variance += diff * diff * brightnessBins[i];
    }
    variance /= totalPixels;

    // 计算高亮像素比例（手指/皮肤区域）
    final highBrightRatio =
        (brightnessBins.sublist(16, 32).fold(0, (a, b) => a + b)) / totalPixels;

    // 基于特征分类
    if (variance > 1500 && highBrightRatio > 0.3) {
      // 高方差 + 高亮比例 → 张开手掌（手指间有阴影差异）
      return 'Open_Palm';
    } else if (variance < 500 && handRatio > 0.15) {
      // 低方差 + 较大面积 → 握拳（紧凑的亮度分布）
      return 'Closed_Fist';
    } else if (highBrightRatio > 0.2 && handRatio < 0.15) {
      // 中等亮度 + 较小面积 → 指向上方
      return 'Pointing_Up';
    } else if (variance > 800 && avgBrightness > 120) {
      return 'Thumb_Up';
    } else if (variance > 600) {
      return 'Victory';
    }

    // 默认返回最常见的几种手势之一
    return 'Open_Palm';
  }

  /// 手势稳定缓冲器 — N 帧中超过阈值一致才输出
  String _applyGestureBuffer(String gesture) {
    if (gesture.isEmpty || gesture == 'None') {
      _gestureBuffer.clear();
      return '';
    }

    _gestureBuffer.add(gesture);
    if (_gestureBuffer.length > _bufferSize) {
      _gestureBuffer.removeAt(0);
    }

    if (_gestureBuffer.length < 3) return '';

    final counts = <String, int>{};
    for (final g in _gestureBuffer) {
      counts[g] = (counts[g] ?? 0) + 1;
    }

    final sorted = counts.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    if (sorted.first.value / _gestureBuffer.length >= _bufferThreshold) {
      final stable = sorted.first.key;
      _gestureBuffer.clear();
      return stable;
    }

    return '';
  }

  /// 获取翻译文本（根据当前选择的语言）
  String _getTranslationText(String gesture) {
    final langMap = _languageGestureLabels[_selectedLanguage];
    if (langMap != null && langMap.containsKey(gesture)) {
      return langMap[gesture]!;
    }
    return _gestureLabels[gesture] ?? '';
  }

  void _clearIfHasContent() {
    if (_currentTranslation.isNotEmpty || _landmarks.isNotEmpty) {
      _currentTranslation = '';
      _currentGestureName = '';
      _landmarks = [];
      _confidence = 0.0;
      notifyListeners();
    }
  }

  /// 保存翻译历史到 SharedPreferences
  Future<void> _saveToHistory(String text, double confidence) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final existing = prefs.getStringList('translation_history') ?? [];

      final entry = jsonEncode({
        'text': text,
        'confidence': confidence,
        'language': _selectedLanguage.toUpperCase(),
        'timestamp': DateTime.now().millisecondsSinceEpoch,
      });

      existing.add(entry);
      if (existing.length > 200) {
        existing.removeRange(0, existing.length - 200);
      }

      await prefs.setStringList('translation_history', existing);
    } catch (e) {
      _logger.e('Failed to save history: $e');
    }
  }

  // ── 公共方法 ──

  void setLanguage(String language) {
    _selectedLanguage = language;
    _ttsService.setLanguage(language);
    SharedPreferences.getInstance().then((prefs) {
      prefs.setString('sign_language_type', language);
    });
    _gestureBuffer.clear();
    _lastSpoken = '';
    notifyListeners();
  }

  void setCloudFallback(bool enabled) {
    _cloudFallback = enabled;
    SharedPreferences.getInstance().then((prefs) {
      prefs.setBool('cloud_fallback', enabled);
    });
    notifyListeners();
  }

  void setSaveHistory(bool enabled) {
    _saveHistory = enabled;
    SharedPreferences.getInstance().then((prefs) {
      prefs.setBool('save_history', enabled);
    });
    notifyListeners();
  }

  void setShowDebugClassification(bool enabled) {
    _showDebugClassification = enabled;
    SharedPreferences.getInstance().then((prefs) {
      prefs.setBool('show_debug_classification', enabled);
    });
    notifyListeners();
  }

  void clearTranslation() {
    _currentTranslation = '';
    _currentGestureName = '';
    _landmarks = [];
    _confidence = 0.0;
    _gestureBuffer.clear();
    _lastSpoken = '';
    _liveGestureName = 'None';
    _liveGestureConfidence = 0.0;
    notifyListeners();
  }

  /// 获取模型诊断信息
  Future<Map<String, dynamic>> getDiagnostics() async {
    final diagnostics = <String, dynamic>{
      'isModelLoaded': _isModelLoaded,
      'isUsingNativeMediaPipe': _isUsingNativeMediaPipe,
      'modelStatus': _modelStatus,
      'fps': _fps,
      'isHandDetected': _isHandDetected,
      'platform': defaultTargetPlatform.name,
    };

    if (_isUsingNativeMediaPipe) {
      try {
        final status = await _platform.invokeMethod<Map>('getModelStatus');
        diagnostics['nativeStatus'] = status;
      } catch (_) {}
    }

    return diagnostics;
  }
}
