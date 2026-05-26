import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// 设置状态管理
class SettingsProvider extends ChangeNotifier {
  String _baiduApiKey = '';
  String _baiduSecretKey = '';
  String _openrouterApiKey = '';
  String _defaultPolishMode = '通用整理';
  String _asrProvider = 'baidu';

  String get baiduApiKey => _baiduApiKey;
  String get baiduSecretKey => _baiduSecretKey;
  String get openrouterApiKey => _openrouterApiKey;
  String get defaultPolishMode => _defaultPolishMode;
  String get asrProvider => _asrProvider;

  List<String> get polishModes => ['通用整理', '会议纪要', '课堂笔记', '采访整理'];

  // 百度配置是否完整
  bool get isBaiduConfigured =>
      _baiduApiKey.isNotEmpty && _baiduSecretKey.isNotEmpty;

  // 所有配置是否完整
  bool get isFullyConfigured =>
      isBaiduConfigured && _openrouterApiKey.isNotEmpty;

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    _baiduApiKey = prefs.getString('baidu_api_key') ?? '';
    _baiduSecretKey = prefs.getString('baidu_secret_key') ?? '';
    _openrouterApiKey = prefs.getString('openrouter_api_key') ?? '';
    _defaultPolishMode = prefs.getString('default_polish_mode') ?? '通用整理';
    _asrProvider = prefs.getString('asr_provider') ?? 'baidu';
    notifyListeners();
  }

  Future<void> _save() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('baidu_api_key', _baiduApiKey);
    await prefs.setString('baidu_secret_key', _baiduSecretKey);
    await prefs.setString('openrouter_api_key', _openrouterApiKey);
    await prefs.setString('default_polish_mode', _defaultPolishMode);
    await prefs.setString('asr_provider', _asrProvider);
  }

  void setBaiduApiKey(String v) { _baiduApiKey = v; _save(); notifyListeners(); }
  void setBaiduSecretKey(String v) { _baiduSecretKey = v; _save(); notifyListeners(); }
  void setOpenrouterApiKey(String v) { _openrouterApiKey = v; _save(); notifyListeners(); }
  void setDefaultPolishMode(String v) { _defaultPolishMode = v; _save(); notifyListeners(); }
  void setAsrProvider(String v) { _asrProvider = v; _save(); notifyListeners(); }
}
