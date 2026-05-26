import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import 'package:path/path.dart' as p;

/// 百度语音识别服务
/// 免费额度：5万条/月
/// 文档：https://cloud.baidu.com/doc/SPEECH/s/ek39uxkfa
class AsrService {
  final String apiKey;
  final String secretKey;
  String? _accessToken;
  DateTime? _tokenExpireTime;

  AsrService({required this.apiKey, required this.secretKey});

  /// 获取百度 API Token
  Future<String> getAccessToken() async {
    // Token 缓存，避免重复请求
    if (_accessToken != null && _tokenExpireTime != null) {
      if (DateTime.now().isBefore(_tokenExpireTime!)) {
        return _accessToken!;
      }
    }

    final url = Uri.parse(
      'https://aip.baidubce.com/oauth/2.0/token'
      '?grant_type=client_credentials'
      '&client_id=$apiKey'
      '&client_secret=$secretKey',
    );

    try {
      final response = await http.post(url);
      final data = jsonDecode(response.body);

      if (data['access_token'] != null) {
        _accessToken = data['access_token'];
        // Token 有效期30天，保守设为29天
        _tokenExpireTime = DateTime.now().add(const Duration(days: 29));
        return _accessToken!;
      } else {
        throw Exception('获取Token失败: ${data['error_description'] ?? data['error']}');
      }
    } catch (e) {
      throw Exception('网络错误，无法获取Token: $e');
    }
  }

  /// 语音转文字
  /// audioPath: 音频文件路径（支持 pcm, wav, amr, m4a）
  /// rate: 采样率 8000 或 16000
  Future<String> transcribe(String audioPath, {int rate = 16000}) async {
    final token = await getAccessToken();

    // 读取音频文件
    final file = File(audioPath);
    if (!await file.exists()) {
      throw Exception('音频文件不存在: $audioPath');
    }

    final audioBytes = await file.readAsBytes();
    final audioBase64 = base64Encode(audioBytes);
    final ext = p.extension(audioPath).toLowerCase().replaceFirst('.', '');

    // 支持的格式映射
    final formatMap = {
      'pcm': 'pcm',
      'wav': 'wav',
      'amr': 'amr',
      'm4a': 'm4a',
      'mp3': 'mp3',
    };
    final format = formatMap[ext] ?? 'wav';

    final url = Uri.parse('https://vop.baidu.com/server_api');

    final body = jsonEncode({
      'format': format,
      'rate': rate,
      'channel': 1,
      'token': token,
      'cuid': 'voice_note_app_${DateTime.now().millisecondsSinceEpoch}',
      'speech': audioBase64,
      'len': audioBytes.length,
    });

    try {
      final response = await http.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: body,
      );

      final data = jsonDecode(response.body);

      if (data['err_no'] == 0 && data['result'] != null) {
        return data['result'][0] as String;
      } else {
        throw Exception('识别失败: ${data['err_msg'] ?? '未知错误'} (code: ${data['err_no']})');
      }
    } catch (e) {
      throw Exception('语音识别请求失败: $e');
    }
  }

  /// 测试 API 连接
  Future<bool> testConnection() async {
    try {
      await getAccessToken();
      return true;
    } catch (_) {
      return false;
    }
  }
}
