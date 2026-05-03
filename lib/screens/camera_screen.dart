import 'package:flutter/material.dart';
import 'package:camera/camera.dart';
import 'package:provider/provider.dart';
import '../services/translation_service.dart';
import '../services/tts_service.dart';
import '../widgets/debug_classification_overlay.dart';
import '../widgets/subtitle_overlay.dart';
import '../widgets/hand_landmark_painter.dart';

class CameraScreen extends StatefulWidget {
  const CameraScreen({super.key});

  @override
  State<CameraScreen> createState() => _CameraScreenState();
}

class _CameraScreenState extends State<CameraScreen>
    with WidgetsBindingObserver {
  CameraController? _controller;
  List<CameraDescription> _cameras = [];
  bool _isInitialized = false;
  bool _isProcessing = false;
  bool _isFrontCamera = true;
  bool _isTtsEnabled = true;
  bool _isTranslating = false;
  String _statusText = '正在初始化摄像头...';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _initCamera();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _controller?.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final controller = _controller;
    if (controller == null || !controller.value.isInitialized) return;

    if (state == AppLifecycleState.inactive) {
      controller.dispose();
    } else if (state == AppLifecycleState.resumed) {
      _initCamera();
    }
  }

  Future<void> _initCamera() async {
    try {
      _cameras = await availableCameras();
      if (_cameras.isEmpty) {
        setState(() => _statusText = '未找到摄像头');
        return;
      }

      final cameraIndex = _isFrontCamera
          ? _cameras
              .indexWhere((c) => c.lensDirection == CameraLensDirection.front)
          : _cameras
              .indexWhere((c) => c.lensDirection == CameraLensDirection.back);

      final selectedCamera = _cameras[cameraIndex >= 0 ? cameraIndex : 0];

      _controller = CameraController(
        selectedCamera,
        ResolutionPreset.medium,
        enableAudio: false,
        imageFormatGroup: ImageFormatGroup.yuv420,
      );

      await _controller!.initialize();

      if (mounted) {
        setState(() {
          _isInitialized = true;
          _statusText = '准备就绪，点击开始翻译';
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _statusText = '摄像头初始化失败: $e');
      }
    }
  }

  Future<void> _toggleTranslation() async {
    if (!_isTranslating) {
      setState(() {
        _isTranslating = true;
        _statusText = '正在识别手语...';
      });
      _startImageStream();
    } else {
      await _controller?.stopImageStream();
      setState(() {
        _isTranslating = false;
        _statusText = '已暂停，点击继续';
      });
    }
  }

  void _startImageStream() {
    final translationService = context.read<TranslationService>();

    _controller?.startImageStream((CameraImage image) async {
      if (_isProcessing) return;
      _isProcessing = true;

      try {
        await translationService.processFrame(image);
      } finally {
        _isProcessing = false;
      }
    });
  }

  Future<void> _switchCamera() async {
    setState(() {
      _isFrontCamera = !_isFrontCamera;
      _isInitialized = false;
    });
    await _controller?.dispose();
    await _initCamera();
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final translationService = context.watch<TranslationService>();
    final ttsService = context.watch<TtsService>();
    final isPortrait =
        MediaQuery.of(context).orientation == Orientation.portrait;
    final previewAspectRatio = (_controller != null && _isInitialized)
        ? (isPortrait
            ? 1 / _controller!.value.aspectRatio
            : _controller!.value.aspectRatio)
        : 9 / 16;

    // Claude Dark Camera: Warm Near-Black
    const cameraBg = Color(0xFF141413);
    const overlayBg = Color(0xE6141413);
    const warmWhite = Color(0xFFFAF9F5);

    return Scaffold(
      backgroundColor: cameraBg,
      body: Stack(
        fit: StackFit.expand,
        children: [
          // ── 摄像头预览 + 关键点覆盖层（统一坐标空间）──
          if (_isInitialized && _controller != null)
            Center(
              child: AspectRatio(
                aspectRatio: previewAspectRatio,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    CameraPreview(_controller!),
                    if (translationService.landmarks.isNotEmpty)
                      CustomPaint(
                        painter: HandLandmarkPainter(
                          landmarks: translationService.landmarks,
                          imageSize: Size(
                            _controller!.value.previewSize?.width ?? 0,
                            _controller!.value.previewSize?.height ?? 0,
                          ),
                          mirror: _isFrontCamera,
                        ),
                      ),
                  ],
                ),
              ),
            )
          else
            Container(
              color: cameraBg,
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const CircularProgressIndicator(
                      color: Color(0xFFD97757),
                      strokeWidth: 2.5,
                    ),
                    const SizedBox(height: 16),
                    Text(
                      _statusText,
                      style: TextStyle(
                        color: warmWhite.withOpacity(0.6),
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
              ),
            ),

          // ── 顶部控制栏 ──
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  // 返回按钮 — Claude Ring shadow
                  _ClaudeCircleButton(
                    icon: Icons.arrow_back,
                    onTap: () => Navigator.pop(context),
                  ),
                  // 置信度 + FPS 指示
                  if (_isTranslating)
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 300),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 7),
                      decoration: BoxDecoration(
                        color: overlayBg,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: warmWhite.withOpacity(0.1),
                          width: 1,
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 8,
                            height: 8,
                            decoration: BoxDecoration(
                              color: _getConfidenceColor(
                                  translationService.confidence),
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            '${(translationService.confidence * 100).toStringAsFixed(0)}%',
                            style: TextStyle(
                              color: warmWhite.withOpacity(0.9),
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          if (translationService.fps > 0) ...[
                            const SizedBox(width: 8),
                            Container(
                              width: 1,
                              height: 12,
                              color: warmWhite.withOpacity(0.2),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              '${translationService.fps.toStringAsFixed(0)} fps',
                              style: TextStyle(
                                color: warmWhite.withOpacity(0.6),
                                fontSize: 11,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  // 切换摄像头
                  _ClaudeCircleButton(
                    icon: Icons.flip_camera_ios_outlined,
                    onTap: _switchCamera,
                  ),
                ],
              ),
            ),
          ),

          // ── 调试分类结果浮层（独立组件） ──
          SafeArea(
            child: DebugClassificationOverlay(
              isVisible: translationService.showDebugClassification,
              isTranslating: _isTranslating,
              isHandDetected: translationService.isHandDetected,
              gestureName: translationService.liveGestureName,
              confidence: translationService.liveGestureConfidence,
            ),
          ),

          // ── 底部字幕和控制区 ──
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            child: SafeArea(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // 字幕显示
                  SubtitleOverlay(
                    text: translationService.currentTranslation,
                    isActive: _isTranslating,
                    gestureName: translationService.currentGestureName,
                  ),

                  const SizedBox(height: 20),

                  // 控制按钮行
                  Padding(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 32, vertical: 16),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        // TTS 开关
                        _ClaudeCircleButton(
                          icon: _isTtsEnabled
                              ? Icons.volume_up
                              : Icons.volume_off,
                          onTap: () {
                            setState(() => _isTtsEnabled = !_isTtsEnabled);
                            ttsService.setEnabled(_isTtsEnabled);
                          },
                          isActive: _isTtsEnabled,
                          size: 48,
                        ),

                        // Claude Design: 开始/停止主按钮
                        GestureDetector(
                          onTap: _isInitialized ? _toggleTranslation : null,
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 250),
                            curve: Curves.easeOutCubic,
                            width: 72,
                            height: 72,
                            decoration: BoxDecoration(
                              color: _isTranslating
                                  ? const Color(0xFFB53333) // Claude Error Red
                                  : const Color(0xFFC96442), // Terracotta
                              shape: BoxShape.circle,
                              // Ring shadow 替代 border
                              border: Border.all(
                                color: warmWhite.withOpacity(0.25),
                                width: 2.5,
                              ),
                            ),
                            child: Icon(
                              _isTranslating ? Icons.stop : Icons.play_arrow,
                              color: warmWhite,
                              size: 30,
                            ),
                          ),
                        ),

                        // 历史记录
                        _ClaudeCircleButton(
                          icon: Icons.history,
                          onTap: () => Navigator.pushNamed(context, '/history'),
                          size: 48,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Color _getConfidenceColor(double confidence) {
    if (confidence >= 0.8) return const Color(0xFF6B8F71); // Sage Green
    if (confidence >= 0.5) return const Color(0xFFD97757); // Terracotta
    return const Color(0xFFB53333); // Error Red
  }
}

/// Claude Design: Ring shadow 圆形按钮
/// 替代传统 drop shadow，使用 1px border 实现精致外观
class _ClaudeCircleButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  final bool isActive;
  final double size;

  const _ClaudeCircleButton({
    required this.icon,
    required this.onTap,
    this.isActive = false,
    this.size = 44,
  });

  @override
  Widget build(BuildContext context) {
    const warmWhite = Color(0xFFFAF9F5);
    const overlayBg = Color(0xE6141413);
    final terracotta = const Color(0xFFC96442);

    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: isActive ? terracotta.withOpacity(0.2) : overlayBg,
          shape: BoxShape.circle,
          border: Border.all(
            color: isActive ? terracotta : warmWhite.withOpacity(0.12),
            width: 1,
          ),
        ),
        child: Icon(
          icon,
          color: isActive ? terracotta : warmWhite.withOpacity(0.8),
          size: size * 0.45,
        ),
      ),
    );
  }
}
