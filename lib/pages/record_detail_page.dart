import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';
import '../models/record_item.dart';
import '../providers/history_provider.dart';
import '../providers/settings_provider.dart';
import '../services/ai_polish_service.dart';

/// 记录详情页 - 原文 + 梳理后对照
class RecordDetailPage extends StatefulWidget {
  final RecordItem record;

  const RecordDetailPage({super.key, required this.record});

  @override
  State<RecordDetailPage> createState() => _RecordDetailPageState();
}

class _RecordDetailPageState extends State<RecordDetailPage>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  late RecordItem _record;
  bool _isPolishing = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _record = widget.record;
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  /// 执行AI梳理
  Future<void> _polish() async {
    if (_record.originalText.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('原文为空，无法梳理')),
      );
      return;
    }

    final settings = context.read<SettingsProvider>();
    if (settings.openrouterApiKey.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('请先在设置中配置 OpenRouter API Key')),
      );
      return;
    }

    setState(() => _isPolishing = true);

    try {
      final service = AiPolishService(apiKey: settings.openrouterApiKey);
      final result = await service.polish(_record.originalText, _record.polishMode);

      final updated = _record.copyWith(polishedText: result);
      await context.read<HistoryProvider>().updateRecord(updated);

      setState(() {
        _record = updated;
        _isPolishing = false;
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('梳理完成 ✓')),
        );
      }
    } catch (e) {
      setState(() => _isPolishing = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('梳理失败: $e')),
        );
      }
    }
  }

  /// 分享/导出
  void _share() {
    final buffer = StringBuffer();
    buffer.writeln('=== 语音笔记 ===');
    buffer.writeln('时间: ${_formatDate(_record.createdAt)}');
    buffer.writeln('时长: ${_formatDuration(_record.duration)}');
    buffer.writeln('');
    buffer.writeln('【原文】');
    buffer.writeln(_record.originalText);
    if (_record.polishedText.isNotEmpty) {
      buffer.writeln('');
      buffer.writeln('【${_record.polishMode}】');
      buffer.writeln(_record.polishedText);
    }
    Share.share(buffer.toString(), subject: _record.title);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          _record.title.isEmpty ? '记录详情' : _record.title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.share_outlined),
            onPressed: _share,
            tooltip: '分享/导出',
          ),
          PopupMenuButton<String>(
            onSelected: (v) async {
              if (v == 'delete') {
                final ok = await showDialog<bool>(
                  context: context,
                  builder: (ctx) => AlertDialog(
                    title: const Text('确认删除'),
                    content: const Text('确定删除此记录？'),
                    actions: [
                      TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('取消')),
                      TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('删除')),
                    ],
                  ),
                );
                if (ok == true && mounted) {
                  await context.read<HistoryProvider>().deleteRecord(_record.id!);
                  Navigator.pop(context);
                }
              }
            },
            itemBuilder: (_) => [
              const PopupMenuItem(value: 'delete', child: Text('删除记录')),
            ],
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(text: '原文'),
            Tab(text: '梳理后'),
            Tab(text: '对照'),
          ],
        ),
      ),
      body: Column(
        children: [
          // 顶部信息栏
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            color: Theme.of(context).colorScheme.surfaceContainerHighest,
            child: Row(
              children: [
                Icon(Icons.access_time, size: 16, color: Theme.of(context).colorScheme.onSurfaceVariant),
                const SizedBox(width: 4),
                Text(_formatDate(_record.createdAt), style: Theme.of(context).textTheme.bodySmall),
                const SizedBox(width: 16),
                Icon(Icons.timer, size: 16, color: Theme.of(context).colorScheme.onSurfaceVariant),
                const SizedBox(width: 4),
                Text(_formatDuration(_record.duration), style: Theme.of(context).textTheme.bodySmall),
                if (_record.polishedText.isNotEmpty) ...[
                  const SizedBox(width: 16),
                  Icon(Icons.auto_awesome, size: 16, color: Theme.of(context).colorScheme.primary),
                  const SizedBox(width: 4),
                  Text(_record.polishMode, style: Theme.of(context).textTheme.bodySmall),
                ],
              ],
            ),
          ),
          // Tab内容
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                _buildOriginalTab(),
                _buildPolishedTab(),
                _buildCompareTab(),
              ],
            ),
          ),
        ],
      ),
      // 底部操作栏
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  onPressed: _isPolishing ? null : _polish,
                  icon: _isPolishing
                      ? const SizedBox(
                          width: 18, height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.auto_awesome),
                  label: Text(_record.polishedText.isEmpty ? '开始梳理' : '重新梳理'),
                ),
              ),
              const SizedBox(width: 12),
              FilledButton.tonalIcon(
                onPressed: _share,
                icon: const Icon(Icons.share),
                label: const Text('导出'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// 原文Tab
  Widget _buildOriginalTab() {
    if (_record.originalText.isEmpty) {
      return const Center(child: Text('暂无原文'));
    }
    return _buildTextCard(_record.originalText, '原文');
  }

  /// 梳理后Tab
  Widget _buildPolishedTab() {
    if (_record.polishedText.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.auto_awesome_outlined, size: 48, color: Theme.of(context).colorScheme.outline),
            const SizedBox(height: 12),
            Text('尚未梳理', style: Theme.of(context).textTheme.bodyLarge),
            const SizedBox(height: 4),
            Text('点击下方"开始梳理"按钮', style: Theme.of(context).textTheme.bodySmall),
          ],
        ),
      );
    }
    return _buildTextCard(_record.polishedText, _record.polishMode);
  }

  /// 对照Tab
  Widget _buildCompareTab() {
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 原文部分
          Container(
            width: double.infinity,
            margin: const EdgeInsets.all(12),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surfaceContainerLowest,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Theme.of(context).colorScheme.outlineVariant),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.mic, size: 16, color: Theme.of(context).colorScheme.primary),
                    const SizedBox(width: 4),
                    Text('原文', style: Theme.of(context).textTheme.labelLarge),
                    const Spacer(),
                    IconButton(
                      icon: const Icon(Icons.copy, size: 18),
                      onPressed: () => _copy(_record.originalText),
                      tooltip: '复制原文',
                    ),
                  ],
                ),
                const Divider(),
                Text(_record.originalText.isEmpty ? '暂无原文' : _record.originalText),
              ],
            ),
          ),
          // 梳理后部分
          Container(
            width: double.infinity,
            margin: const EdgeInsets.fromLTRB(12, 0, 12, 12),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.primaryContainer.withOpacity(0.3),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Theme.of(context).colorScheme.primary.withOpacity(0.3)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.auto_awesome, size: 16, color: Theme.of(context).colorScheme.primary),
                    const SizedBox(width: 4),
                    Text(_record.polishMode, style: Theme.of(context).textTheme.labelLarge),
                    const Spacer(),
                    IconButton(
                      icon: const Icon(Icons.copy, size: 18),
                      onPressed: _record.polishedText.isEmpty ? null : () => _copy(_record.polishedText),
                      tooltip: '复制梳理结果',
                    ),
                  ],
                ),
                const Divider(),
                Text(_record.polishedText.isEmpty ? '尚未梳理' : _record.polishedText),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTextCard(String text, String label) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(label, style: Theme.of(context).textTheme.labelLarge),
              IconButton(
                icon: const Icon(Icons.copy, size: 20),
                onPressed: () => _copy(text),
                tooltip: '复制',
              ),
            ],
          ),
          const SizedBox(height: 8),
          SelectableText(
            text,
            style: Theme.of(context).textTheme.bodyLarge?.copyWith(height: 1.6),
          ),
        ],
      ),
    );
  }

  void _copy(String text) {
    Clipboard.setData(ClipboardData(text: text));
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('已复制到剪贴板'), duration: Duration(seconds: 1)),
    );
  }

  String _formatDate(DateTime dt) {
    return '${dt.year}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')} '
        '${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
  }

  String _formatDuration(int seconds) {
    final m = seconds ~/ 60;
    final s = seconds % 60;
    return '${m}分${s}秒';
  }
}
