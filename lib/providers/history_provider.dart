import 'package:flutter/foundation.dart';
import '../models/record_item.dart';
import '../services/database_service.dart';

/// 历史记录状态管理
class HistoryProvider extends ChangeNotifier {
  final DatabaseService _dbService = DatabaseService();
  List<RecordItem> _items = [];
  bool _isLoading = false;

  List<RecordItem> get items => _items;
  bool get isLoading => _isLoading;

  /// 从数据库加载所有记录
  Future<void> loadRecords() async {
    _isLoading = true;
    notifyListeners();

    try {
      _items = await _dbService.getAll();
    } catch (e) {
      debugPrint('加载记录失败: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// 添加新记录
  Future<RecordItem?> addRecord(RecordItem item) async {
    try {
      final id = await _dbService.insert(item);
      final newItem = item.copyWith(id: id);
      _items.insert(0, newItem);
      notifyListeners();
      return newItem;
    } catch (e) {
      debugPrint('添加记录失败: $e');
      return null;
    }
  }

  /// 更新记录
  Future<bool> updateRecord(RecordItem item) async {
    try {
      await _dbService.update(item);
      final index = _items.indexWhere((e) => e.id == item.id);
      if (index != -1) {
        _items[index] = item;
        notifyListeners();
      }
      return true;
    } catch (e) {
      debugPrint('更新记录失败: $e');
      return false;
    }
  }

  /// 删除记录
  Future<bool> deleteRecord(int id) async {
    try {
      await _dbService.delete(id);
      _items.removeWhere((e) => e.id == id);
      notifyListeners();
      return true;
    } catch (e) {
      debugPrint('删除记录失败: $e');
      return false;
    }
  }

  /// 根据ID获取记录
  RecordItem? getById(int id) {
    try {
      return _items.firstWhere((e) => e.id == id);
    } catch (_) {
      return null;
    }
  }
}
