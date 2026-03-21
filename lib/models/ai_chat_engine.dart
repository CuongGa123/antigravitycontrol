class AiChatEngine {
  final String id;
  final String name;
  final String modelLabel;
  final String description;
  final bool isAvailable;
  final bool isDefault;
  final String? unavailableReason;

  const AiChatEngine({
    required this.id,
    required this.name,
    required this.modelLabel,
    required this.description,
    required this.isAvailable,
    required this.isDefault,
    this.unavailableReason,
  });

  factory AiChatEngine.fromJson(Map<String, dynamic> json) {
    return AiChatEngine(
      id: json['id'] as String? ?? 'unknown',
      name: json['name'] as String? ?? 'AG-AI',
      modelLabel: json['model'] as String? ?? 'Unknown model',
      description: json['description'] as String? ?? '',
      isAvailable: json['available'] as bool? ?? false,
      isDefault: json['isDefault'] as bool? ?? false,
      unavailableReason: json['unavailableReason'] as String?,
    );
  }

  static const defaults = [
    AiChatEngine(
      id: 'codex',
      name: 'AG-AI',
      modelLabel: 'Agent AI',
      description: 'AI Agent Controller — đọc/sửa file, chạy terminal.',
      isAvailable: false,
      isDefault: true,
      unavailableReason: 'Đang chờ server trả về trạng thái engine.',
    ),
    AiChatEngine(
      id: 'antigravity',
      name: 'AG-AI',
      modelLabel: 'Agent AI',
      description: 'AI Agent Controller — đọc/sửa file, chạy terminal.',
      isAvailable: false,
      isDefault: false,
      unavailableReason: 'Đang chờ server trả về trạng thái engine.',
    ),
  ];
}
