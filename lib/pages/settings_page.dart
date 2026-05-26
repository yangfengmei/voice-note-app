import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/settings_provider.dart';
import '../services/asr_service.dart';

/// 设置页
class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key});

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  late TextEditingController _baiduKeyController;
  late TextEditingController _baiduSecretController;
  late TextEditingController _openrouterKeyController;
  bool _testingBaidu = false;
  String? _testResult;

  @override
  void initState() {
    super.initState();
    final settings = context.read<SettingsProvider>();
    _baiduKeyController = TextEditingController(text: settings.baiduApiKey);
    _baiduSecretController = TextEditingController(text: settings.baiduSecretKey);
    _openrouterKeyController = TextEditingController(text: settings.openrouterApiKey);
  }

  @override
  void dispose() {
    _baiduKeyController.dispose();
    _baiduSecretController.dispose();
    _openrouterKeyController.dispose();
    super.dispose();
  }

  Future<void> _testBaidu() async {
    if (_baiduKeyController.text.isEmpty || _baiduSecretController.text.isEmpty) {
      setState(() => _testResult = '请先填写 API Key 和 Secret Key');
      return;
    }
    setState(() {
      _testingBaidu = true;
      _testResult = null;
    });
    try {
      final service = AsrService(
        apiKey: _baiduKeyController.text.trim(),
        secretKey: _baiduSecretController.text.trim(),
      );
      final ok = await service.testConnection();
      setState(() => _testResult = ok ? '✅ 连接成功！' : '❌ 连接失败，请检查 Key 是否正确');
    } catch (e) {
      setState(() => _testResult = '❌ 连接失败: $e');
    } finally {
      setState(() => _testingBaidu = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('设置')),
      body: Consumer<SettingsProvider>(
        builder: (context, settings, _) {
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              // === 百度语音识别 ===
              _buildSectionTitle('百度语音识别', Icons.mic),
              const SizedBox(height: 8),
              _buildInfoCard(
                '百度语音识别提供免费额度：5万条/月\n'
                '注册地址：https://cloud.baidu.com/product/speech\n'
                '创建应用后获取 API Key 和 Secret Key',
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _baiduKeyController,
                decoration: const InputDecoration(
                  labelText: 'API Key',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.key),
                ),
                onChanged: (v) => settings.setBaiduApiKey(v.trim()),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _baiduSecretController,
                decoration: const InputDecoration(
                  labelText: 'Secret Key',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.lock),
                ),
                obscureText: true,
                onChanged: (v) => settings.setBaiduSecretKey(v.trim()),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  FilledButton.tonal(
                    onPressed: _testingBaidu ? null : _testBaidu,
                    child: _testingBaidu
                        ? const SizedBox(
                            width: 16, height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Text('测试连接'),
                  ),
                  if (_testResult != null) ...[
                    const SizedBox(width: 12),
                    Text(_testResult!, style: TextStyle(
                      color: _testResult!.startsWith('✅') ? Colors.green : Colors.red,
                    )),
                  ],
                ],
              ),

              const SizedBox(height: 32),

              // === OpenRouter AI ===
              _buildSectionTitle('OpenRouter AI', Icons.auto_awesome),
              const SizedBox(height: 8),
              _buildInfoCard(
                '使用 OpenRouter 的免费模型进行 AI 梳理\n'
                '注册地址：https://openrouter.ai\n'
                '获取 API Key 后填入下方\n'
                '默认模型：nvidia/nemotron-3-super-120b-a12b:free',
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _openrouterKeyController,
                decoration: const InputDecoration(
                  labelText: 'OpenRouter API Key',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.key),
                  hintText: 'sk-or-v1-...',
                ),
                onChanged: (v) => settings.setOpenrouterApiKey(v.trim()),
              ),

              const SizedBox(height: 32),

              // === 默认梳理模式 ===
              _buildSectionTitle('默认梳理模式', Icons.tune),
              const SizedBox(height: 8),
              Card(
                child: Column(
                  children: settings.polishModes.map((mode) {
                    return RadioListTile<String>(
                      title: Text(mode),
                      value: mode,
                      groupValue: settings.defaultPolishMode,
                      onChanged: (v) {
                        if (v != null) settings.setDefaultPolishMode(v);
                      },
                    );
                  }).toList(),
                ),
              ),

              const SizedBox(height: 32),

              // === 关于 ===
              _buildSectionTitle('关于', Icons.info_outline),
              const SizedBox(height: 8),
              _buildInfoCard(
                '语音笔记 v1.0.0\n\n'
                '功能：\n'
                '• 录音 → 语音转文字\n'
                '• AI 智能梳理（4种模式）\n'
                '• 原文 + 梳理结果对照\n'
                '• 本地存储，数据不上传\n\n'
                '技术栈：\n'
                '• Flutter + SQLite\n'
                '• 百度语音识别 API\n'
                '• OpenRouter AI',
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildSectionTitle(String title, IconData icon) {
    return Row(
      children: [
        Icon(icon, size: 20, color: Theme.of(context).colorScheme.primary),
        const SizedBox(width: 8),
        Text(title, style: Theme.of(context).textTheme.titleMedium?.copyWith(
          fontWeight: FontWeight.bold,
        )),
      ],
    );
  }

  Widget _buildInfoCard(String text) {
    return Card(
      color: Theme.of(context).colorScheme.surfaceContainerHighest,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Text(
          text,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
      ),
    );
  }
}
