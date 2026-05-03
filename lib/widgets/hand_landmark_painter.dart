import 'package:flutter/material.dart';

/// 手部关键点可视化 Painter — Claude Design
/// 将 MediaPipe Hands 检测到的 21 个关键点绘制在摄像头预览上
/// 使用统一的 Terracotta 色系
class HandLandmarkPainter extends CustomPainter {
  final List<dynamic> landmarks;
  final Size imageSize;
  final bool mirror; // 前置摄像头时需要镜像翻转 X 坐标

  HandLandmarkPainter({
    required this.landmarks,
    required this.imageSize,
    this.mirror = false,
  });

  // Claude Design 色板
  static const _lineColor = Color(0xFFD97757); // Light Terracotta
  static const _pointColor = Color(0xFFC96442); // Terracotta
  static const _tipColor = Color(0xFFB55A3A); // Deep Terracotta
  static const _wristColor = Color(0xFFA8503A); // Dark Terracotta
  static const _lineShadowColor = Color(0x40C96442); // Terracotta 25%

  // MediaPipe 手部骨架连接关系
  static const List<List<int>> _connections = [
    // 大拇指
    [0, 1], [1, 2], [2, 3], [3, 4],
    // 食指
    [0, 5], [5, 6], [6, 7], [7, 8],
    // 中指
    [5, 9], [9, 10], [10, 11], [11, 12],
    // 无名指
    [9, 13], [13, 14], [14, 15], [15, 16],
    // 小指
    [13, 17], [17, 18], [18, 19], [19, 20],
    // 手掌
    [0, 17],
  ];

  // 指尖索引
  static const _fingertips = [4, 8, 12, 16, 20];

  @override
  void paint(Canvas canvas, Size size) {
    if (landmarks.isEmpty) return;

    // CameraPreview 内部以 BoxFit.cover 绘制纹理，这里复用同样映射，避免骨架偏移。
    final hasValidImageSize = imageSize.width > 0 && imageSize.height > 0;
    final needsQuarterTurn = hasValidImageSize &&
        ((imageSize.width >= imageSize.height) != (size.width >= size.height));
    final effectiveImageSize =
        needsQuarterTurn ? Size(imageSize.height, imageSize.width) : imageSize;

    final FittedSizes? fitted = hasValidImageSize
        ? applyBoxFit(BoxFit.cover, effectiveImageSize, size)
        : null;
    final Rect? sourceRect = hasValidImageSize
        ? Alignment.center.inscribe(
            fitted!.source,
            Offset.zero & effectiveImageSize,
          )
        : null;
    final Rect? destRect = hasValidImageSize
        ? Alignment.center.inscribe(
            fitted!.destination,
            Offset.zero & size,
          )
        : null;

    // 辅助函数：归一化坐标 [0,1] 转屏幕坐标。
    Offset toScreen(dynamic lm) {
      final rawX =
          lm is Map<String, double> ? lm['x']! : (lm['x'] as num).toDouble();
      final rawY =
          lm is Map<String, double> ? lm['y']! : (lm['y'] as num).toDouble();

      // 识别输入常为横向纹理，而预览可能是竖向，先做四分之一旋转矫正。
      double normalizedX = rawX;
      double normalizedY = rawY;
      if (needsQuarterTurn) {
        // 前后摄像头的纹理方向不同，四分之一旋转方向需要区分处理。
        final rotatedX = mirror ? normalizedY : (1.0 - normalizedY);
        final rotatedY = mirror ? (1.0 - normalizedX) : normalizedX;
        normalizedX = rotatedX;
        normalizedY = rotatedY;
      }

      // 前置摄像头：CameraPreview 自动镜像，骨架同步翻转 X。
      final x = mirror ? (1.0 - normalizedX) : normalizedX;

      if (!hasValidImageSize || sourceRect == null || destRect == null) {
        return Offset(x * size.width, normalizedY * size.height);
      }

      final srcX = x * effectiveImageSize.width;
      final srcY = normalizedY * effectiveImageSize.height;

      final mappedX =
          (srcX - sourceRect.left) * destRect.width / sourceRect.width +
              destRect.left;
      final mappedY =
          (srcY - sourceRect.top) * destRect.height / sourceRect.height +
              destRect.top;

      return Offset(mappedX, mappedY);
    }

    // ── 绘制骨架连线（带阴影层） ──
    final shadowPaint = Paint()
      ..color = _lineShadowColor
      ..strokeWidth = 4
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    final linePaint = Paint()
      ..color = _lineColor
      ..strokeWidth = 2.5
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    for (final conn in _connections) {
      if (conn[0] < landmarks.length && conn[1] < landmarks.length) {
        final p1 = toScreen(landmarks[conn[0]]);
        final p2 = toScreen(landmarks[conn[1]]);
        canvas.drawLine(p1, p2, shadowPaint);
        canvas.drawLine(p1, p2, linePaint);
      }
    }

    // ── 绘制关键点 ──
    for (int i = 0; i < landmarks.length; i++) {
      final pt = toScreen(landmarks[i]);
      final isTip = _fingertips.contains(i);

      // 外圈光晕
      if (isTip) {
        final glowPaint = Paint()
          ..color = _tipColor.withOpacity(0.2)
          ..style = PaintingStyle.fill;
        canvas.drawCircle(pt, 12, glowPaint);
      }

      // 主点
      canvas.drawCircle(
        pt,
        isTip ? 7 : 4.5,
        Paint()
          ..color = isTip ? _tipColor : (i == 0 ? _wristColor : _pointColor)
          ..style = PaintingStyle.fill,
      );

      // 内圈高光
      if (isTip) {
        canvas.drawCircle(
          pt,
          3,
          Paint()
            ..color = Colors.white.withOpacity(0.6)
            ..style = PaintingStyle.fill,
        );
      }
    }
  }

  @override
  bool shouldRepaint(HandLandmarkPainter oldDelegate) {
    return oldDelegate.landmarks != landmarks;
  }
}
