class ChatMessage {
  final String id;
  final String message;
  final bool isUser;
  final DateTime timestamp;
  final String messageType; // info, success, warning, error, emergency
  final String? agentLabel;
  final String? modelLabel;
  final String? engineId;

  ChatMessage({
    required this.id,
    required this.message,
    required this.isUser,
    required this.timestamp,
    this.messageType = 'info',
    this.agentLabel,
    this.modelLabel,
    this.engineId,
  });

  bool get isRetryable => messageType == 'agent_error';

  factory ChatMessage.fromUser(String message, {String? engineId}) {
    return ChatMessage(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      message: message,
      isUser: true,
      timestamp: DateTime.now(),
      engineId: engineId,
    );
  }

  factory ChatMessage.fromAgent(Map<String, dynamic> data) {
    return ChatMessage(
      id: '${DateTime.now().millisecondsSinceEpoch}_agent',
      message: data['message'] ?? '',
      isUser: false,
      timestamp: DateTime.now(),
      messageType: data['messageType'] ?? 'info',
      agentLabel: data['agentLabel'] as String?,
      modelLabel: data['modelLabel'] as String?,
      engineId: data['engineId'] as String?,
    );
  }

  factory ChatMessage.system(String message) {
    return ChatMessage(
      id: '${DateTime.now().millisecondsSinceEpoch}_sys',
      message: message,
      isUser: false,
      timestamp: DateTime.now(),
      messageType: 'info',
      agentLabel: 'SYSTEM',
    );
  }
}
