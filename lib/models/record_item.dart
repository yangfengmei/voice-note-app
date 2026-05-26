/// 语音记录数据模型
class RecordItem {
  final int? id;
  final String title;
  final String originalText; // 原始转写文本
  final String polishedText; // AI梳理后文本
  final String polishMode; // 梳理模式
  final String audioPath; // 音频文件路径
  final int duration; // 录音时长（秒）
  final DateTime createdAt; // 创建时间

  const RecordItem({
    this.id,
    required this.title,
    required this.originalText,
    required this.polishedText,
    required this.polishMode,
    required this.audioPath,
    required this.duration,
    required this.createdAt,
  });

  /// 是否已经过AI梳理
  bool get isPolished => polishedText.isNotEmpty;

  /// 从数据库Map转换为对象
  factory RecordItem.fromMap(Map<String, dynamic> map) {
    return RecordItem(
      id: map['id'] as int?,
      title: map['title'] as String? ?? '',
      originalText: map['original_text'] as String? ?? '',
      polishedText: map['polished_text'] as String? ?? '',
      polishMode: map['polish_mode'] as String? ?? '通用整理',
      audioPath: map['audio_path'] as String? ?? '',
      duration: map['duration'] as int? ?? 0,
      createdAt: DateTime.parse(map['created_at'] as String),
    );
  }

  /// 转换为数据库Map
  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'title': title,
      'original_text': originalText,
      'polished_text': polishedText,
      'polish_mode': polishMode,
      'audio_path': audioPath,
      'duration': duration,
      'created_at': createdAt.toIso8601String(),
    };
  }

  /// 复制并更新部分字段
  RecordItem copyWith({
    int? id,
    String? title,
    String? originalText,
    String? polishedText,
    String? polishMode,
    String? audioPath,
    int? duration,
    DateTime? createdAt,
  }) {
    return RecordItem(
      id: id ?? this.id,
      title: title ?? this.title,
      originalText: originalText ?? this.originalText,
      polishedText: polishedText ?? this.polishedText,
      polishMode: polishMode ?? this.polishMode,
      audioPath: audioPath ?? this.audioPath,
      duration: duration ?? this.duration,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  String toString() {
    return 'RecordItem{id: $id, title: $title, duration: $duration, createdAt: $createdAt}';
  }
}
