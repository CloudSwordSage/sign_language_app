import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/translation_service.dart';
import '../services/tts_service.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Scaffold(
      backgroundColor: colors.surface,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ── 顶部标题栏 ──
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '手语翻译',
                        style: theme.textTheme.headlineMedium?.copyWith(
                          color: colors.primary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Sign Language Translator',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colors.onSurfaceVariant,
                          letterSpacing: 0.5,
                        ),
                      ),
                    ],
                  ),
                  // Claude Design: Ring shadow 按钮
                  Container(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: colors.outlineVariant,
                        width: 1,
                      ),
                    ),
                    child: IconButton(
                      onPressed: () =>
                          Navigator.pushNamed(context, '/settings'),
                      icon: Icon(
                        Icons.settings_outlined,
                        color: colors.onSurfaceVariant,
                        size: 22,
                      ),
                      style: IconButton.styleFrom(
                        backgroundColor: Colors.transparent,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                    ),
                  ),
                ],
              ),

              // ── AI 模型状态 Banner ──
              Consumer<TranslationService>(
                builder: (_, service, __) {
                  return Container(
                    margin: const EdgeInsets.only(top: 20),
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 10),
                    decoration: BoxDecoration(
                      color: colors.primaryContainer,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: colors.primary.withOpacity(0.2),
                        width: 1,
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          service.isModelLoaded
                              ? Icons.check_circle_outline
                              : Icons.hourglass_top_outlined,
                          color: colors.primary,
                          size: 18,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            service.modelStatus,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: colors.onSurface,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                        if (service.isModelLoaded && service.fps > 0)
                          Text(
                            '${service.fps.toStringAsFixed(0)} FPS',
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: colors.primary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                      ],
                    ),
                  );
                },
              ),

              const SizedBox(height: 24),

              // ── 主要入口卡片 ──
              _StartCard(
                onTap: () => Navigator.pushNamed(context, '/camera'),
                theme: theme,
                colors: colors,
              ),

              const SizedBox(height: 20),

              // ── 功能特性说明 ──
              Row(
                children: [
                  Expanded(
                    child: _FeatureChip(
                      icon: Icons.speed_outlined,
                      label: '实时识别',
                      color: colors.secondaryContainer,
                      textColor: colors.onSecondaryContainer,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _FeatureChip(
                      icon: Icons.volume_up_outlined,
                      label: '语音播报',
                      color: colors.tertiaryContainer,
                      textColor: colors.onTertiaryContainer,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _FeatureChip(
                      icon: Icons.subtitles_outlined,
                      label: '字幕显示',
                      color: colors.primaryContainer,
                      textColor: colors.onPrimaryContainer,
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 28),

              // ── 支持的手语类型 ──
              Text(
                '支持的手语',
                style: theme.textTheme.titleMedium,
              ),
              const SizedBox(height: 12),
              const _LanguageSelector(),

              const SizedBox(height: 28),

              // ── 历史记录入口 ──
              _HistoryPreview(
                onTap: () => Navigator.pushNamed(context, '/history'),
                theme: theme,
                colors: colors,
              ),

              const Spacer(),

              // ── 底部提示 ──
              Center(
                child: Text(
                  '将手语手势对准摄像头即可开始翻译',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
              const SizedBox(height: 12),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Claude Design: 编辑式主卡片 ──
class _StartCard extends StatelessWidget {
  final VoidCallback onTap;
  final ThemeData theme;
  final ColorScheme colors;

  const _StartCard({
    required this.onTap,
    required this.theme,
    required this.colors,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(28),
        decoration: BoxDecoration(
          color: colors.primary,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(
          children: [
            // 左侧内容
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Claude Design: 编辑风格标签
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: colors.onPrimary.withOpacity(0.15),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      'Claude Design v3.0',
                      style: TextStyle(
                        color: colors.onPrimary.withOpacity(0.8),
                        fontSize: 11,
                        fontWeight: FontWeight.w500,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    '开始翻译',
                    style: TextStyle(
                      color: colors.onPrimary,
                      fontSize: 24,
                      fontWeight: FontWeight.w500,
                      fontFamily: 'Georgia',
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '打开摄像头，实时识别手语手势',
                    style: TextStyle(
                      color: colors.onPrimary.withOpacity(0.7),
                      fontSize: 14,
                    ),
                  ),
                ],
              ),
            ),
            // 右侧图标
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                color: colors.onPrimary.withOpacity(0.12),
                borderRadius: BorderRadius.circular(18),
              ),
              child: Icon(
                Icons.camera_alt_outlined,
                color: colors.onPrimary,
                size: 32,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Claude Design: Ring shadow 特性芯片 ──
class _FeatureChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final Color textColor;

  const _FeatureChip({
    required this.icon,
    required this.label,
    required this.color,
    required this.textColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 10),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: textColor.withOpacity(0.1),
          width: 1,
        ),
      ),
      child: Column(
        children: [
          Icon(icon, color: textColor, size: 22),
          const SizedBox(height: 6),
          Text(
            label,
            style: TextStyle(
              color: textColor,
              fontSize: 12,
              fontWeight: FontWeight.w500,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

// ── Claude Design: 语言选择器（同步到 TranslationService） ──
class _LanguageSelector extends StatelessWidget {
  const _LanguageSelector();

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final service = context.watch<TranslationService>();

    final languages = [
      {'code': 'csl', 'name': '中国手语', 'flag': '🇨🇳'},
      {'code': 'asl', 'name': '美国手语', 'flag': '🇺🇸'},
      {'code': 'bsl', 'name': '英国手语', 'flag': '🇬🇧'},
    ];

    return Row(
      children: languages.map((lang) {
        final isSelected = service.selectedLanguage == lang['code'];
        return Padding(
          padding: const EdgeInsets.only(right: 8),
          child: GestureDetector(
            onTap: () => service.setLanguage(lang['code']!),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 250),
              curve: Curves.easeOutCubic,
              padding:
                  const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              decoration: BoxDecoration(
                color: isSelected
                    ? colors.primary
                    : colors.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: isSelected
                      ? colors.primary
                      : colors.outlineVariant,
                  width: 1,
                ),
              ),
              child: Text(
                '${lang['flag']} ${lang['name']}',
                style: TextStyle(
                  color: isSelected
                      ? colors.onPrimary
                      : colors.onSurfaceVariant,
                  fontSize: 13,
                  fontWeight: isSelected ? FontWeight.w500 : FontWeight.w400,
                ),
              ),
            ),
          ),
        );
      }).toList(),
    );
  }
}

// ── Claude Design: 历史预览卡片 ──
class _HistoryPreview extends StatelessWidget {
  final VoidCallback onTap;
  final ThemeData theme;
  final ColorScheme colors;

  const _HistoryPreview({
    required this.onTap,
    required this.theme,
    required this.colors,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: colors.surfaceContainerLow,
          borderRadius: BorderRadius.circular(16),
          // Claude Ring shadow
          border: Border.all(
            color: colors.outlineVariant,
            width: 1,
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: colors.primaryContainer,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                Icons.history_outlined,
                color: colors.primary,
                size: 20,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '翻译历史',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '查看之前的翻译记录',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              Icons.chevron_right,
              color: colors.onSurfaceVariant,
              size: 20,
            ),
          ],
        ),
      ),
    );
  }
}
