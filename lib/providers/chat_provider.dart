import 'dart:async';
import 'package:flutter/material.dart';
import '../models/chat_message.dart';
import '../models/agent_status.dart';
import '../services/websocket_service.dart';

class ChatProvider extends ChangeNotifier {
  final WebSocketService _wsService = WebSocketService();
  final List<ChatMessage> _messages = [];
  AgentStatus _status = AgentStatus();
  bool _isConnected = false;
  bool _isTyping = false;
  String _serverIp = '18.143.182.63';
  int _serverPort = 3000;

  List<ChatMessage> get messages => List.unmodifiable(_messages);
  AgentStatus get status => _status;
  bool get isConnected => _isConnected;
  bool get isTyping => _isTyping;
  String get serverIp => _serverIp;
  int get serverPort => _serverPort;

  StreamSubscription? _messageSub;
  StreamSubscription? _connectionSub;

  ChatProvider() {
    _messageSub = _wsService.messages.listen(_handleMessage);
    _connectionSub = _wsService.connectionStatus.listen(_handleConnection);
  }

  void setServerConfig(String ip, int port) {
    _serverIp = ip;
    _serverPort = port;
    notifyListeners();
  }

  Future<void> connect() async {
    final url = 'ws://$_serverIp:$_serverPort';
    _addSystemMessage('🔄 Đang kết nối tới $url...');
    try {
      await _wsService.connect(url);
    } catch (e) {
      _addSystemMessage('❌ Không thể kết nối: $e');
    }
  }

  void disconnect() {
    _wsService.dispose();
    _isConnected = false;
    _addSystemMessage('🔌 Đã ngắt kết nối.');
    notifyListeners();
  }

  void sendMessage(String text) {
    if (text.trim().isEmpty) return;

    final userMessage = ChatMessage.fromUser(text.trim());
    _messages.add(userMessage);
    notifyListeners();

    _wsService.sendMessage(text.trim());
  }

  void _handleMessage(Map<String, dynamic> data) {
    final type = data['type'] as String? ?? '';

    switch (type) {
      case 'typing':
        _isTyping = data['isTyping'] ?? false;
        notifyListeners();
        break;

      case 'agent_response':
        _isTyping = false;
        final agentMessage = ChatMessage.fromAgent(data);
        _messages.add(agentMessage);
        if (data['state'] != null) {
          _status = AgentStatus.fromJson(data['state'] as Map<String, dynamic>);
        }
        notifyListeners();
        break;

      case 'state_update':
        if (data['state'] != null) {
          _status = AgentStatus.fromJson(data['state'] as Map<String, dynamic>);
          notifyListeners();
        }
        break;

      case 'error':
        _isTyping = false;
        final errorMessage = ChatMessage(
          id: DateTime.now().millisecondsSinceEpoch.toString(),
          message: data['message'] ?? 'Lỗi không xác định',
          isUser: false,
          timestamp: DateTime.now(),
          messageType: 'error',
        );
        _messages.add(errorMessage);
        notifyListeners();
        break;
    }
  }

  void _handleConnection(bool connected) {
    _isConnected = connected;
    if (connected) {
      _addSystemMessage('✅ Đã kết nối thành công!');
    } else {
      _addSystemMessage('⚠️ Mất kết nối. Đang thử kết nối lại...');
    }
    notifyListeners();
  }

  void _addSystemMessage(String text) {
    _messages.add(ChatMessage.system(text));
    notifyListeners();
  }

  void clearMessages() {
    _messages.clear();
    notifyListeners();
  }

  @override
  void dispose() {
    _messageSub?.cancel();
    _connectionSub?.cancel();
    _wsService.dispose();
    super.dispose();
  }
}
