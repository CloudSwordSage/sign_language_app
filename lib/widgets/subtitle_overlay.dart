import 'package:flutter/material.dart';

/// 字幕覆盖层 Widget — Claude Design
/// 显示在摄像头画面底部，用于展示实时翻译结果
class SubtitleOverlay extends StatefulWidget {
  final String text;
  final bool isActive;
  final String? gestureName;

  const SubtitleOverlay({
    super.key,
    required this.text,
    required this.isActive,
    this.gestureName,
  });

  @override
  State<SubtitleOverlay> createState() => _SubtitleOverlayState();
}

class _SubtitleOverlayState extends State<SubtitleOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _fadeAnim;
  late final Animation<Offset> _slideAnim;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 350),
    );
    _fadeAnim = CurvedAnimation(parent: _controller, curve: Curves.easeOut);
    _slideAnim = Tween<Offset>(
      begin: const Offset(0, 0.2),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic));
  }

  @override
  void didUpdateWidget(SubtitleOverlay oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.text != oldWidget.text && widget.text.isNotEmpty) {
      _controller.forward(from: 0);
    }
    if (widget.text.isEmpty) {
      _controller.reverse();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.isActive && widget.text.isEmpty) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: FadeTransition(
        opacity: _fadeAnim,
        child: SlideTransition(
          position: _slideAnim,
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
            decoration: BoxDecoration(
              // Claude 暗色覆盖：Warm Near-Black
              color: const Color(0xE6141413),
              borderRadius: BorderRadius.circular(20),
              // Ring shadow 代替传统 drop shadow
              border: Border.all(
                color: Colors.white.withOpacity(0.12),
                width: 1,
              ),
            ),
            child: widget.text.isNotEmpty
                ? Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // 手势名称标签
                      if (widget.gestureName != null &&
                          widget.gestureName!.isNotEmpty)
                        Container(
                          margin: const EdgeInsets.only(bottom: 8),
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 3),
                          decoration: BoxDecoration(
                            color: const Color(0xFFC96442).withOpacity(0.2),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            widget.gestureName!,
                            style: TextStyle(
                              color: const Color(0xFFD97757),
                              fontSize: 11,
                              fontWeight: FontWeight.w500,
                              letterSpacing: 0.5,
                            ),
                          ),
                        ),
                      // 翻译文本
                      Text(
                        widget.text,
                        style: const TextStyle(
                          color: Color(0xFFFAF9F5), // Ivory
                          fontSize: 24,
                          fontWeight: FontWeight.w500,
                          letterSpacing: 1.2,
                          height: 1.4,
                          fontFamily: 'Georgia',
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  )
                : Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: const Color(0xFFD97757).withOpacity(0.7),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Text(
                        '等待手势...',
                        style: TextStyle(
                          color: const Color(0xFFFAF9F5).withOpacity(0.5),
                          fontSize: 14,
                        ),
                      ),
                    ],
                  ),
          ),
        ),
      ),
    );
  }
}
