import 'dart:convert';
import 'package:http/http.dart' as http;

/// AI文本梳理服务（基于 OpenRouter API）
class AiPolishService {
  final String apiKey;
  final String baseUrl;

  AiPolishService({
    required this.apiKey,
    this.baseUrl = 'https://openrouter.ai/api/v1',
  });

  /// 根据梳理模式生成对应的系统提示词
  String _getSystemPrompt(String mode) {
    switch (mode) {
      case '会议纪要':
        return '''你是一个专业的会议记录助手。请将以下语音转写文本整理成规范的会议纪要格式：

## 会议纪要

### 议题
（提取讨论的主要议题）

### 讨论要点
（整理各方观点和讨论内容）

### 结论
（明确达成的共识和决定）

### 待办事项
（列出需要跟进的任务，注明负责人）

要求：
- 使用正式规范的书面语言
- 去除口语化表达、语气词、重复内容
- 保持原文的核心信息不丢失
- 使用Markdown格式''';

      case '课堂笔记':
        return '''你是一个专业的学习助手。请将以下语音转写文本整理成结构化的课堂笔记：

## 课堂笔记

### 主题
（本节课的主题）

### 核心知识点
（提炼关键概念、定义、原理）

### 重点内容
（重要公式、定理、案例等）

### 补充说明
（其他有价值的信息）

### 复习要点
（需要重点记忆和理解的内容）

要求：
- 使用清晰易懂的语言
- 去除口语化表达和无关内容
- 突出关键知识点
- 使用Markdown格式''';

      case '采访整理':
        return '''你是一个专业的采访编辑。请将以下语音转写文本整理成规范的采访记录：

## 采访记录

### 采访对象
（如能识别）

（以Q&A格式整理对话）

**Q:** （问题）
**A:** （回答）

要求：
- 使用Q&A对话格式
- 去除口语化表达，保留原意
- 整理逻辑顺序
- 使用Markdown格式''';

      default: // 通用整理
        return '''你是一个专业的文字编辑。请将以下语音转写文本进行整理和优化：

要求：
1. 去除口语化表达（嗯、啊、那个、就是说等语气词）
2. 去除重复、冗余的内容
3. 合理分段，使结构清晰
4. 使用规范的标点符号
5. 保持原文的核心意思不变
6. 使文字通顺流畅
7. 使用Markdown格式，可适当使用小标题和列表''';
    }
  }

  /// 对文本进行AI梳理
  Future<String> polish(String text, String mode) async {
    if (text.trim().isEmpty) {
      throw Exception('输入文本为空');
    }

    final url = Uri.parse('$baseUrl/chat/completions');

    final body = jsonEncode({
      'model': 'nvidia/nemotron-3-super-120b-a12b:free',
      'messages': [
        {'role': 'system', 'content': _getSystemPrompt(mode)},
        {'role': 'user', 'content': text},
      ],
      'temperature': 0.3,
      'max_tokens': 4096,
    });

    final response = await http.post(
      url,
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $apiKey',
        'HTTP-Referer': 'https://voice-note-app.com',
        'X-Title': '语音笔记',
      },
      body: body,
    );

    if (response.statusCode != 200) {
      throw Exception('AI梳理请求失败: HTTP ${response.statusCode}\n${response.body}');
    }

    final data = jsonDecode(response.body);
    final choices = data['choices'] as List<dynamic>?;
    if (choices == null || choices.isEmpty) {
      throw Exception('AI未返回有效结果');
    }

    final message = choices[0]['message'] as Map<String, dynamic>?;
    if (message == null) {
      throw Exception('AI响应格式异常');
    }

    return (message['content'] as String?)?.trim() ?? '';
  }
}
