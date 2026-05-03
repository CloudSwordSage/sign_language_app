import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/tts_service.dart';
import '../services/translation_service.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final tts = context.watch<TtsService>();
    final translation = context.watch<TranslationService>();

    return Scaffold(
      appBar: AppBar(
        title: Text(
          '设置',
          style: theme.textTheme.titleLarge,
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // ── 手语识别 ──
          _SectionHeader(title: '手语识别', colors: colors),
          const SizedBox(height: 8),
          _ClaudeSettingCard(
            colors: colors,
            children: [
              _DropdownTile(
                icon: Icons.language,
                title: '默认手语类型',
                value: translation.selectedLanguage,
                items: const {
                  'csl': '中国手语（CSL）',
                  'asl': '美国手语（ASL）',
                  'bsl': '英国手语（BSL）',
                },
                onChanged: (v) => translation.setLanguage(v!),
              ),
              const ClaudeDivider(),
              _SwitchTile(
                icon: Icons.cloud_outlined,
                title: '云端辅助识别',
                subtitle: '低置信度时自动使用云端大模型',
                value: translation.cloudFallback,
                onChanged: (v) => translation.setCloudFallback(v),
              ),
              const ClaudeDivider(),
              _SwitchTile(
                icon: Icons.bug_report_outlined,
                title: '调试分类结果',
                subtitle: '在摄像头页显示实时分类与置信度',
                value: translation.showDebugClassification,
                onChanged: (v) => translation.setShowDebugClassification(v),
              ),
            ],
          ),

          const SizedBox(height: 24),

          // ── 语音播报 ──
          _SectionHeader(title: '语音播报', colors: colors),
          const SizedBox(height: 8),
          _ClaudeSettingCard(
            colors: colors,
            children: [
              _SwitchTile(
                icon: Icons.volume_up_outlined,
                title: '语音播报',
                subtitle: '翻译结果自动朗读',
                value: tts.isEnabled,
                onChanged: (v) => tts.setEnabled(v),
              ),
              const ClaudeDivider(),
              _SliderTile(
                icon: Icons.speed_outlined,
                title: '语速',
                value: tts.speed,
                min: 0.5,
                max: 2.0,
                label: '${tts.speed.toStringAsFixed(1)}x',
                onChanged: (v) => tts.setSpeed(v),
              ),
              const ClaudeDivider(),
              _SliderTile(
                icon: Icons.music_note_outlined,
                title: '音调',
                value: tts.pitch,
                min: 0.5,
                max: 2.0,
                label: tts.pitch.toStringAsFixed(1),
                onChanged: (v) => tts.setPitch(v),
              ),
            ],
          ),

          const SizedBox(height: 24),

          // ── 数据与隐私 ──
          _SectionHeader(title: '数据与隐私', colors: colors),
          const SizedBox(height: 8),
          _ClaudeSettingCard(
            colors: colors,
            children: [
              _SwitchTile(
                icon: Icons.history_outlined,
                title: '保存翻译历史',
                subtitle: '历史记录仅存储在本地设备',
                value: translation.saveHistory,
                onChanged: (v) => translation.setSaveHistory(v),
              ),
            ],
          ),

          const SizedBox(height: 24),

          // ── 关于 ──
          _SectionHeader(title: '关于', colors: colors),
          const SizedBox(height: 8),
          _ClaudeSettingCard(
            colors: colors,
            children: [
              _InfoTile(
                icon: Icons.info_outline,
                title: '版本',
                trailing: '3.0.0 (Claude Design)',
                colors: colors,
              ),
              const ClaudeDivider(),
              _InfoTile(
                icon: Icons.auto_awesome_outlined,
                title: '设计风格',
                trailing: 'Claude (Anthropic)',
                colors: colors,
              ),
              const ClaudeDivider(),
              _InfoTile(
                icon: Icons.memory_outlined,
                title: '识别引擎',
                trailing: translation.isUsingNativeMediaPipe
                    ? 'MediaPipe Native'
                    : 'Built-in Fallback',
                colors: colors,
              ),
            ],
          ),

          const SizedBox(height: 40),
        ],
      ),
    );
  }
}

// ── Claude Design: Section Header ──
class _SectionHeader extends StatelessWidget {
  final String title;
  final ColorScheme colors;

  const _SectionHeader({required this.title, required this.colors});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 4),
      child: Text(
        title,
        style: Theme.of(context).textTheme.labelLarge?.copyWith(
              color: colors.primary,
              fontWeight: FontWeight.w500,
              letterSpacing: 0.5,
            ),
      ),
    );
  }
}

// ── Claude Design: Setting Card (Ring shadow, 无 elevation) ──
class _ClaudeSettingCard extends StatelessWidget {
  final List<Widget> children;
  final ColorScheme colors;

  const _ClaudeSettingCard({required this.children, required this.colors});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: colors.surfaceContainerLow,
        borderRadius: BorderRadius.circular(16),
        // Claude Ring shadow: 1px border 替代 drop shadow
        border: Border.all(
          color: colors.outlineVariant,
          width: 1,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(children: children),
    );
  }
}

// ── Claude Design: Divider ──
class ClaudeDivider extends StatelessWidget {
  const ClaudeDivider();

  @override
  Widget build(BuildContext context) {
    return Divider(
      height: 1,
      indent: 56,
      endIndent: 16,
      color: Theme.of(context).colorScheme.outlineVariant,
    );
  }
}

// ── Claude Design: Switch Tile ──
class _SwitchTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  const _SwitchTile({
    required this.icon,
    required this.title,
    this.subtitle,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return SwitchListTile(
      secondary: Icon(icon, size: 22),
      title: Text(
        title,
        style: const TextStyle(fontWeight: FontWeight.w500),
      ),
      subtitle: subtitle != null
          ? Text(
              subtitle!,
              style: Theme.of(context).textTheme.bodySmall,
            )
          : null,
      value: value,
      onChanged: onChanged,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
    );
  }
}

// ── Claude Design: Dropdown Tile ──
class _DropdownTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String value;
  final Map<String, String> items;
  final ValueChanged<String?> onChanged;

  const _DropdownTile({
    required this.icon,
    required this.title,
    required this.value,
    required this.items,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return ListTile(
      leading: Icon(icon, size: 22),
      title: Text(
        title,
        style: const TextStyle(fontWeight: FontWeight.w500),
      ),
      trailing: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: colors.surfaceContainer,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: colors.outlineVariant,
            width: 1,
          ),
        ),
        child: DropdownButton<String>(
          value: value,
          underline: const SizedBox(),
          isDense: true,
          icon: const Icon(Icons.arrow_drop_down, size: 18),
          items: items.entries
              .map((e) =>
                  DropdownMenuItem(value: e.key, child: Text(e.value, style: const TextStyle(fontSize: 13))))
              .toList(),
          onChanged: onChanged,
        ),
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
    );
  }
}

// ── Claude Design: Slider Tile ──
class _SliderTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final double value;
  final double min;
  final double max;
  final String label;
  final ValueChanged<double> onChanged;

  const _SliderTile({
    required this.icon,
    required this.title,
    required this.value,
    required this.min,
    required this.max,
    required this.label,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        children: [
          Icon(icon, color: colors.onSurfaceVariant, size: 22),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                          fontWeight: FontWeight.w500, fontSize: 14),
                    ),
                    Text(
                      label,
                      style: TextStyle(
                        color: colors.primary,
                        fontWeight: FontWeight.w600,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
                Slider(
                  value: value,
                  min: min,
                  max: max,
                  onChanged: onChanged,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ── Claude Design: Info Tile ──
class _InfoTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String trailing;
  final ColorScheme colors;

  const _InfoTile({
    required this.icon,
    required this.title,
    required this.trailing,
    required this.colors,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Icon(icon, color: colors.onSurfaceVariant, size: 22),
      title: Text(
        title,
        style: const TextStyle(fontWeight: FontWeight.w500),
      ),
      trailing: Text(
        trailing,
        style: TextStyle(
          color: colors.onSurfaceVariant,
          fontSize: 13,
        ),
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
    );
  }
}
