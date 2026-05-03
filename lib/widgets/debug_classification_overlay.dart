import 'package:flutter/material.dart';

/// 调试分类结果浮层。
///
/// 用于实时展示原始分类标签和置信度，便于回归识别行为。
class DebugClassificationOverlay extends StatelessWidget {
  final bool isVisible;
  final bool isTranslating;
  final bool isHandDetected;
  final String gestureName;
  final double confidence;

  const DebugClassificationOverlay({
    super.key,
    required this.isVisible,
    required this.isTranslating,
    required this.isHandDetected,
    required this.gestureName,
    required this.confidence,
  });

  @override
  Widget build(BuildContext context) {
    if (!isVisible) return const SizedBox.shrink();

    final safeGesture = gestureName.isEmpty ? 'None' : gestureName;
    final safeConfidence = (confidence * 100).clamp(0.0, 100.0);
    final statusText =
        !isTranslating ? '未开始识别' : (isHandDetected ? '检测到手' : '未检测到手');

    return IgnorePointer(
      child: Align(
        alignment: Alignment.topLeft,
        child: Container(
          margin: const EdgeInsets.only(top: 82, left: 16),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          constraints: const BoxConstraints(maxWidth: 260),
          decoration: BoxDecoration(
            color: const Color(0xD0141413),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: Colors.white.withOpacity(0.15),
              width: 1,
            ),
          ),
          child: DefaultTextStyle(
            style: const TextStyle(
              color: Color(0xFFF2F1EC),
              fontSize: 12,
              height: 1.3,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'DEBUG CLASSIFICATION',
                  style: TextStyle(
                    color: Color(0xFFD97757),
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0.6,
                    fontSize: 11,
                  ),
                ),
                const SizedBox(height: 6),
                Text('状态: $statusText'),
                Text('分类: $safeGesture'),
                Text('置信度: ${safeConfidence.toStringAsFixed(1)}%'),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
