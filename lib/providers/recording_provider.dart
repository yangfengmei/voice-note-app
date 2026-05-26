import 'package:flutter/foundation.dart';
import 'package:record/record.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;
import 'dart:async';
import 'dart:io';
import 'dart:math';

/// 录音状态管理
class RecordingProvider extends ChangeNotifier {
  final AudioRecorder _recorder = AudioRecorder();
  Timer? _durationTimer;
  Timer? _amplitudeTimer;

  bool _isRecording = false;
  bool _isPaused = false;
  int _duration = 0; // 秒
  double _amplitude = 0.0; // 0.0 ~ 1.0
  String _audioPath = '';
  Amplitude? _lastAmplitude;

  bool get isRecording => _isRecording;
  bool get isPaused => _isPaused;
  int get duration => _duration;
  double get amplitude => _amplitude;
  String get audioPath => _audioPath;

  /// 格式化时长显示 mm:ss
  String get formattedDuration {
    final minutes = _duration ~/ 60;
    final seconds = _duration % 60;
    return '${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';
  }

  /// 开始录音
  Future<bool> startRecording() async {
    try {
      // 申请麦克风权限
      final status = await Permission.microphone.request();
      if (!status.isGranted) {
        throw Exception('需要麦克风权限才能录音');
      }

      // 检查录音器是否可用
      if (!await _recorder.hasPermission()) {
        throw Exception('麦克风权限被拒绝');
      }

      // 生成音频文件路径
      final dir = await getApplicationDocumentsDirectory();
      final timestamp = DateTime.now().millisecondsSinceEpoch;
      _audioPath = p.join(dir.path, 'recordings', 'recording_$timestamp.pcm');

      // 确保目录存在
      final recDir = p.dirname(_audioPath);
      await Directory(recDir).create(recursive: true);

      // 开始录音（PCM格式）
      await _recorder.start(
        const RecordConfig(
          encoder: AudioEncoder.pcm16bit,
          sampleRate: 16000,
          numChannels: 1,
        ),
        path: _audioPath,
      );

      _isRecording = true;
      _isPaused = false;
      _duration = 0;
      _amplitude = 0.0;
      notifyListeners();

      // 启动计时器
      _startTimers();

      return true;
    } catch (e) {
      debugPrint('开始录音失败: $e');
      rethrow;
    }
  }

  /// 暂停录音
  Future<void> pauseRecording() async {
    if (!_isRecording || _isPaused) return;

    try {
      await _recorder.pause();
      _isPaused = true;
      _durationTimer?.cancel();
      _amplitudeTimer?.cancel();
      notifyListeners();
    } catch (e) {
      debugPrint('暂停录音失败: $e');
    }
  }

  /// 恢复录音
  Future<void> resumeRecording() async {
    if (!_isRecording || !_isPaused) return;

    try {
      await _recorder.resume();
      _isPaused = false;
      _startTimers();
      notifyListeners();
    } catch (e) {
      debugPrint('恢复录音失败: $e');
    }
  }

  /// 停止录音，返回音频文件路径
  Future<String?> stopRecording() async {
    if (!_isRecording) return null;

    try {
      _durationTimer?.cancel();
      _amplitudeTimer?.cancel();

      final path = await _recorder.stop();
      _isRecording = false;
      _isPaused = false;
      _amplitude = 0.0;
      notifyListeners();

      return path ?? _audioPath;
    } catch (e) {
      debugPrint('停止录音失败: $e');
      _isRecording = false;
      _isPaused = false;
      notifyListeners();
      return null;
    }
  }

  /// 取消录音（删除文件）
  Future<void> cancelRecording() async {
    _durationTimer?.cancel();
    _amplitudeTimer?.cancel();

    await _recorder.stop();
    _isRecording = false;
    _isPaused = false;
    _duration = 0;
    _amplitude = 0.0;
    notifyListeners();

    // 删除临时文件
    if (_audioPath.isNotEmpty) {
      try {
        final file = File(_audioPath);
        if (await file.exists()) {
          await file.delete();
        }
      } catch (_) {}
      _audioPath = '';
    }
  }

  /// 启动计时器和音量监测
  void _startTimers() {
    // 时长计时器
    _durationTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      _duration++;
      notifyListeners();
    });

    // 音量监测计时器
    _amplitudeTimer = Timer.periodic(const Duration(milliseconds: 100), (_) async {
      try {
        final amp = await _recorder.getAmplitude();
        // 将分贝值归一化到 0~1
        final current = amp.current ?? -160.0;
        _amplitude = _normalizeAmplitude(current);
        _lastAmplitude = amp;
        notifyListeners();
      } catch (_) {}
    });
  }

  /// 将分贝值归一化到 0~1
  double _normalizeAmplitude(double db) {
    const minDb = -60.0;
    const maxDb = -10.0;
    if (db <= minDb) return 0.0;
    if (db >= maxDb) return 1.0;
    return (db - minDb) / (maxDb - minDb);
  }

  @override
  void dispose() {
    _durationTimer?.cancel();
    _amplitudeTimer?.cancel();
    _recorder.dispose();
    super.dispose();
  }
}
