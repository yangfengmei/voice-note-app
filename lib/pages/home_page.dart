import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/recording_provider.dart';
import '../providers/history_provider.dart';
import '../providers/settings_provider.dart';
import '../models/record_item.dart';
import '../services/asr_service.dart';
import '../services/ai_polish_service.dart';
import '../widgets/record_button.dart';
import '../widgets/waveform_painter.dart';
import '../widgets/record_list_item.dart';
import 'settings_page.dart';
import 'record_detail_page.dart';

/// 首页
class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            // 顶部栏
            _buildAppBar(context),
            // 录音区域
            Expanded(
              flex: 3,
              child: _buildRecordingArea(context),
            ),
            // 历史记录区域
            Expanded(
              flex: 2,
              child: _buildHistorySection(context),
            ),
          ],
        ),
      ),
    );
  }

  /// 构建顶部栏
  Widget _buildAppBar(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            '语音笔记',
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
          ),
          Row(
            children: [
              // 配置状态指示
              Consumer<SettingsProvider>(
                builder: (context, settings, _) {
                  final isConfigured = settings.isFullyConfigured;
                  return Tooltip(
                    message: isConfigured ? '配置完整' : '请先在设置中配置API Key',
                    child: Icon(
                      isConfigured ? Icons.check_circle : Icons.warning_amber,
                      color: isConfigured
                          ? Colors.green
                          : Colors.orange,
                      size: 20,
                    ),
                  );
                },
              ),
              const SizedBox(width: 8),
              IconButton(
                icon: const Icon(Icons.settings_outlined),
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (_) => const SettingsPage()),
                  );
                },
                tooltip: '设置',
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// 构建录音区域
  Widget _buildRecordingArea(BuildContext context) {
    return Consumer<RecordingProvider>(
      builder: (context, recording, _) {
        return Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // 录音按钮
              RecordButton(
                isRecording: recording.isRecording,
                isPaused: recording.isPaused,
                onTap: () => _handleRecordButtonTap(context, recording),
                size: 100,
              ),
              const SizedBox(height: 20),
              // 时长显示
              Text(
                recording.formattedDuration,
                style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                      fontWeight: FontWeight.w300,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
              ),
              const SizedBox(height: 8),
              Text(
                _getStatusText(recording),
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
              ),
              const SizedBox(height: 20),
              // 波形动画
              if (recording.isRecording)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 40),
                  child: WaveformWidget(
                    amplitude: recording.amplitude,
                    color: recording.isPaused
                        ? Colors.grey
                        : Theme.of(context).colorScheme.primary,
                    height: 50,
                  ),
                ),
              // 暂停/恢复按钮
              if (recording.isRecording) ...[
                const SizedBox(height: 20),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    // 暂停/恢复按钮
                    FilledButton.tonalIcon(
                      onPressed: () {
                        if (recording.isPaused) {
                          recording.resumeRecording();
                        } else {
                          recording.pauseRecording();
                        }
                      },
                      icon: Icon(
                          recording.isPaused ? Icons.play_arrow : Icons.pause),
                      label: Text(recording.isPaused ? '继续录音' : '暂停'),
                    ),
                    const SizedBox(width: 16),
                    // 停止并保存按钮
                    FilledButton.icon(
                      onPressed: () =>
                          _stopAndSaveRecording(context, recording),
                      icon: const Icon(Icons.stop),
                      label: const Text('保存'),
                      style: FilledButton.styleFrom(
                        backgroundColor: Theme.of(context).colorScheme.error,
                        foregroundColor: Theme.of(context).colorScheme.onError,
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        );
      },
    );
  }

  /// 获取状态文本
  String _getStatusText(RecordingProvider recording) {
    if (!recording.isRecording) {
      return '点击按钮开始录音';
    }
    if (recording.isPaused) {
      return '录音已暂停';
    }
    return '正在录音...';
  }

  /// 处理录音按钮点击
  Future<void> _handleRecordButtonTap(
    BuildContext context,
    RecordingProvider recording,
  ) async {
    if (recording.isRecording) return;
    await recording.startRecording();
  }

  /// 停止录音并保存
  Future<void> _stopAndSaveRecording(
    BuildContext context,
    RecordingProvider recording,
  ) async {
    final audioPath = await recording.stopRecording();
    if (audioPath == null || audioPath.isEmpty) return;

    final duration = recording.duration;
    if (duration < 1) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('录音时间太短，已丢弃')),
        );
      }
      return;
    }

    if (!context.mounted) return;

    // 显示处理中对话框
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => const _ProcessingDialog(),
    );

    try {
      final settings = context.read<SettingsProvider>();

      // 1. 语音转文字
      String originalText = '';
      bool asrSuccess = false;

      if (settings.isBaiduConfigured) {
        try {
          final asrService = AsrService(
            apiKey: settings.baiduApiKey,
            secretKey: settings.baiduSecretKey,
          );
          originalText = await asrService.transcribe(audioPath);
          asrSuccess = true;
        } catch (e) {
          debugPrint('ASR转录失败: $e');
        }
      }

      if (!asrSuccess) {
        originalText = '（语音识别失败，请在设置中检查百度API配置）';
      }

      // 2. 创建记录
      final title = originalText.length > 20
          ? originalText.substring(0, 20)
          : originalText;

      final settings2 = context.read<SettingsProvider>();
      final newItem = RecordItem(
        title: title,
        originalText: originalText,
        polishedText: '',
        polishMode: settings2.defaultPolishMode,
        audioPath: audioPath,
        duration: duration,
        createdAt: DateTime.now(),
      );

      // 3. 保存到数据库
      if (!context.mounted) return;
      final savedItem = await context.read<HistoryProvider>().addRecord(newItem);

      if (!context.mounted) return;
      Navigator.of(context).pop(); // 关闭处理对话框

      // 4. 跳转到详情页
      if (savedItem != null) {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => RecordDetailPage(record: savedItem),
          ),
        );
      }
    } catch (e) {
      debugPrint('处理录音失败: $e');
      if (context.mounted) {
        Navigator.of(context).pop();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('处理录音失败: $e')),
        );
      }
    }
  }

  /// 构建历史记录区域
  Widget _buildHistorySection(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // 标题
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '最近记录',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
              ),
              Consumer<HistoryProvider>(
                builder: (context, history, _) {
                  if (history.items.isEmpty) return const SizedBox.shrink();
                  return TextButton(
                    onPressed: () => history.loadRecords(),
                    child: const Text('刷新'),
                  );
                },
              ),
            ],
          ),
        ),
        // 列表
        Expanded(
          child: Consumer<HistoryProvider>(
            builder: (context, history, _) {
              if (history.isLoading) {
                return const Center(child: CircularProgressIndicator());
              }

              if (history.items.isEmpty) {
                return Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.inbox_outlined,
                        size: 48,
                        color: Theme.of(context)
                            .colorScheme
                            .onSurfaceVariant
                            .withOpacity(0.5),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        '暂无录音记录',
                        style: Theme.of(context)
                            .textTheme
                            .bodyMedium
                            ?.copyWith(
                              color: Theme.of(context)
                                  .colorScheme
                                  .onSurfaceVariant
                                  .withOpacity(0.5),
                            ),
                      ),
                    ],
                  ),
                );
              }

              return ListView.builder(
                padding: const EdgeInsets.only(bottom: 16),
                itemCount: history.items.length,
                itemBuilder: (context, index) {
                  final item = history.items[index];
                  return RecordListItem(
                    item: item,
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => RecordDetailPage(record: item),
                        ),
                      );
                    },
                    onDelete: () async {
                      final confirmed = await showDialog<bool>(
                        context: context,
                        builder: (ctx) => AlertDialog(
                          title: const Text('确认删除'),
                          content: const Text('确定要删除这条记录吗？此操作不可撤销。'),
                          actions: [
                            TextButton(
                              onPressed: () => Navigator.pop(ctx, false),
                              child: const Text('取消'),
                            ),
                            TextButton(
                              onPressed: () => Navigator.pop(ctx, true),
                              child: const Text('删除'),
                            ),
                          ],
                        ),
                      );
                      if (confirmed == true && context.mounted) {
                        await context.read<HistoryProvider>().deleteRecord(item.id!);
                      }
                    },
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }
}

/// 处理中对话框
class _ProcessingDialog extends StatelessWidget {
  const _ProcessingDialog();

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      content: Row(
        children: [
          const CircularProgressIndicator(),
          const SizedBox(width: 24),
          Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('正在处理录音'),
              const SizedBox(height: 4),
              Text(
                '语音识别中，请稍候...',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ),
        ],
      ),
    );
  }
}
