import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import '../models/ai_chat_engine.dart';
import '../models/chat_message.dart';
import '../models/file_node.dart';
import '../models/terminal_output.dart';
import '../services/http_api_service.dart';
import '../services/websocket_service.dart';

class IdeProvider extends ChangeNotifier {
  final WebSocketService _ws = WebSocketService();
  late final HttpApiService _http;

  // Connection mode
  bool _useRest = true; // default: REST API (remote server)
  static const String _defaultRestUrl =
      'http://18.143.182.63:3000';

  // Connection
  bool _isConnected = false;
  String _serverIp = '18.143.182.63';
  int _serverPort = 3000;
  String _restBaseUrl = _defaultRestUrl;
  Map<String, dynamic>? _workspaceInfo;

  // Files
  List<FileNode> _files = [];
  String _currentPath = '.';
  List<String> _pathHistory = ['.'];
  String? _currentFilePath;
  String? _currentFileContent;
  String? _currentFileLanguage;

  // Chat
  final List<ChatMessage> _messages = [];
  bool _isTyping = false;
  String _typingStatus = 'Đang chờ yêu cầu...';
  String? _typingAgentLabel;
  String? _typingModelLabel;
  List<AiChatEngine> _chatEngines = List<AiChatEngine>.from(
    AiChatEngine.defaults,
  );
  String _selectedChatEngineId = 'codex';

  // Terminal
  final List<TerminalOutput> _terminalOutputs = [];
  bool _isRunning = false;

  // Browser
  String? _browserUrl;

  // Build
  String _buildState = 'idle'; // idle, building, success, error, cancelled
  final List<String> _buildLogs = [];
  String? _apkDownloadUrl;

  // Tab
  int _currentTab = 0;

  // Getters
  bool get isConnected => _isConnected;
  bool get useRest => _useRest;
  String get serverIp => _serverIp;
  int get serverPort => _serverPort;
  String get restBaseUrl => _restBaseUrl;
  Map<String, dynamic>? get workspaceInfo => _workspaceInfo;
  String? get browserUrl => _browserUrl;
  String get buildState => _buildState;
  List<String> get buildLogs => List.unmodifiable(_buildLogs);
  String? get apkDownloadUrl => _apkDownloadUrl;
  List<FileNode> get files => _files;
  String get currentPath => _currentPath;
  List<String> get pathHistory => _pathHistory;
  String? get currentFilePath => _currentFilePath;
  String? get currentFileContent => _currentFileContent;
  String? get currentFileLanguage => _currentFileLanguage;
  List<ChatMessage> get messages => List.unmodifiable(_messages);
  bool get isTyping => _isTyping;
  String get typingStatus => _typingStatus;
  String? get typingAgentLabel => _typingAgentLabel;
  String? get typingModelLabel => _typingModelLabel;
  List<AiChatEngine> get chatEngines => List.unmodifiable(_chatEngines);
  AiChatEngine get selectedChatEngine {
    for (final engine in _chatEngines) {
      if (engine.id == _selectedChatEngineId) {
        return engine;
      }
    }
    return _chatEngines.first;
  }

  List<TerminalOutput> get terminalOutputs =>
      List.unmodifiable(_terminalOutputs);
  bool get isRunning => _isRunning;
  int get currentTab => _currentTab;

  StreamSubscription? _msgSub;
  StreamSubscription? _connSub;

  IdeProvider() {
    _http = HttpApiService(_restBaseUrl);
    _msgSub = _ws.messages.listen(_handleMessage);
    _connSub = _ws.connectionStatus.listen(_handleConnection);
    // Auto-connect with REST API
    connect();
  }

  void setTab(int index) {
    _currentTab = index;
    notifyListeners();
  }

  void setServerConfig(String ip, int port) {
    _serverIp = ip;
    _serverPort = port;
    // Auto-detect REST mode: if IP is remote, use REST
    if (ip.contains('.') && !_isLocalIp(ip)) {
      _useRest = true;
      // Build REST URL
      final scheme = port == 443 ? 'https' : 'http';
      final basePath = port == 443 ? '/agentai' : '';
      _restBaseUrl = '$scheme://$ip:$port$basePath';
      _http.setBaseUrl(_restBaseUrl);
    } else {
      _useRest = false;
    }
    notifyListeners();
  }

  bool _isLocalIp(String ip) {
    return ip.startsWith('192.168.') ||
        ip.startsWith('10.') ||
        ip.startsWith('172.') ||
        ip == 'localhost' ||
        ip == '127.0.0.1';
  }

  void openBrowser(String url) {
    _browserUrl = url;
    _currentTab = 4;
    notifyListeners();
  }

  void clearBrowserUrl() {
    _browserUrl = null;
  }

  void selectChatEngine(String engineId) {
    if (_selectedChatEngineId == engineId) return;
    for (final engine in _chatEngines) {
      if (engine.id == engineId) {
        _selectedChatEngineId = engineId;
        notifyListeners();
        return;
      }
    }
  }

  Future<void> connect() async {
    if (_useRest) {
      await _connectRest();
    } else {
      _addSystemMessage('🔄 Đang kết nối WebSocket...');
      await _ws.connect('ws://$_serverIp:$_serverPort');
    }
  }

  /// Connect via REST API — fetch /health to verify
  Future<void> _connectRest() async {
    _addSystemMessage('🔄 Đang kết nối server...');
    try {
      final data = await _http.health();
      _isConnected = true;
      _workspaceInfo = data['workspace'] as Map<String, dynamic>?;
      final engines = (data['chatEngines'] as List? ?? [])
          .map((e) => AiChatEngine.fromJson(e as Map<String, dynamic>))
          .toList();
      _setChatEngines(engines);
      _addSystemMessage('✅ Đã kết nối server thành công! (REST API)');
      // Auto-load files
      _listFilesRest('.');
    } catch (e) {
      _isConnected = false;
      _addSystemMessage('❌ Không thể kết nối server: ${e.toString()}');
    }
    notifyListeners();
  }

  // === File Operations ===
  void listFiles([String? path]) {
    final p = path ?? _currentPath;
    if (_useRest) {
      _listFilesRest(p);
    } else {
      _ws.sendMessage(
        jsonEncode({
          'action': 'list_files',
          'data': {'path': p},
        }),
      );
    }
  }

  Future<void> _listFilesRest(String path) async {
    try {
      final data = await _http.listFiles(path);
      final items = (data['items'] as List? ?? [])
          .map((e) => FileNode.fromJson(e as Map<String, dynamic>))
          .toList();
      _files = items;
      _currentPath = data['path'] as String? ?? path;
      notifyListeners();
    } catch (e) {
      _addSystemMessage('❌ Lỗi tải files: ${e.toString()}');
    }
  }

  void openFile(String path) {
    if (_useRest) {
      _openFileRest(path);
    } else {
      _ws.sendMessage(
        jsonEncode({
          'action': 'read_file',
          'data': {'path': path},
        }),
      );
    }
  }

  Future<void> _openFileRest(String path) async {
    try {
      final data = await _http.readFile(path);
      _currentFilePath = data['path'] as String?;
      _currentFileContent = data['content'] as String?;
      _currentFileLanguage = data['language'] as String?;
      _currentTab = 2; // Switch to code tab
      notifyListeners();
    } catch (e) {
      _addSystemMessage('❌ Lỗi đọc file: ${e.toString()}');
    }
  }

  void navigateTo(String path) {
    _currentPath = path;
    _pathHistory.add(path);
    listFiles(path);
    notifyListeners();
  }

  void navigateBack() {
    if (_pathHistory.length > 1) {
      _pathHistory.removeLast();
      _currentPath = _pathHistory.last;
      listFiles(_currentPath);
      notifyListeners();
    }
  }

  void navigateToRoot() {
    _currentPath = '.';
    _pathHistory = ['.'];
    listFiles('.');
    notifyListeners();
  }

  // === AI Chat ===
  void sendChatMessage(String text) {
    if (text.trim().isEmpty) return;
    final engine = selectedChatEngine;
    _messages.add(
      ChatMessage.fromUser(text.trim(), engineId: _selectedChatEngineId),
    );
    _isTyping = true;
    _typingStatus = 'Đang phân tích yêu cầu...';
    _typingAgentLabel = engine.name;
    _typingModelLabel = engine.modelLabel;
    notifyListeners();

    if (_useRest) {
      _sendChatRest(text.trim());
    } else {
      _ws.sendMessage(
        jsonEncode({
          'action': 'chat',
          'data': {'message': text.trim(), 'engine': _selectedChatEngineId},
        }),
      );
    }
  }

  Future<void> _sendChatRest(String message) async {
    try {
      final data = await _http.sendChat(message, _selectedChatEngineId);
      _isTyping = false;
      final isSuccess = data['success'] == true;

      String msgType;
      if (isSuccess) {
        msgType = 'success';
      } else {
        msgType = 'agent_error';
      }

      final msg = ChatMessage.fromAgent({
        'message': data['message'] ?? '',
        'messageType': msgType,
        'agentLabel': data['agentName'] ?? 'AG-AI',
        'modelLabel': data['model'] ?? '',
        'engineId': data['engine'] ?? _selectedChatEngineId,
      });
      _messages.add(msg);
      _resetTypingState();

      // If code was generated
      if (data['filePath'] != null) {
        _currentFilePath = data['filePath'] as String?;
        if (data['code'] != null) {
          _currentFileContent = data['code'] as String?;
          _currentFileLanguage = data['language'] as String? ?? 'dart';
        }
        // Refresh file list
        _listFilesRest(_currentPath);
      }
      notifyListeners();
    } catch (e) {
      _isTyping = false;
      _resetTypingState();
      final errMsg = ChatMessage.fromAgent({
        'message': '❌ Lỗi kết nối: ${e.toString()}',
        'messageType': 'agent_error',
        'agentLabel': 'AG-AI',
        'modelLabel': '',
        'engineId': _selectedChatEngineId,
      });
      _messages.add(errMsg);
      notifyListeners();
    }
  }

  // === Terminal ===
  void runCommand(String command) {
    if (command.trim().isEmpty) return;
    _terminalOutputs.add(TerminalOutput(text: '\$ $command', type: 'system'));
    _isRunning = true;
    notifyListeners();

    if (_useRest) {
      _runCommandRest(command.trim());
    } else {
      _ws.sendMessage(
        jsonEncode({
          'action': 'terminal',
          'data': {'command': command.trim()},
        }),
      );
    }
  }

  Future<void> _runCommandRest(String command) async {
    try {
      final data = await _http.runTerminal(command);
      _isRunning = false;
      final output = data['output'] as String? ?? '';
      if (output.isNotEmpty) {
        _addTerminalOutput(output, 'stdout');
      }
      final success = data['success'] == true;
      _addTerminalOutput(
        success ? '✅ Done' : '❌ Failed: ${data['error'] ?? ""}',
        'system',
      );
      notifyListeners();
    } catch (e) {
      _isRunning = false;
      _addTerminalOutput('❌ Lỗi: ${e.toString()}', 'stderr');
      notifyListeners();
    }
  }

  /// Alias for [runCommand] — used by Build & Run button.
  void runTerminalCommand(String command) => runCommand(command);

  void clearTerminal() {
    _terminalOutputs.clear();
    notifyListeners();
  }

  // === Search ===
  void searchFiles(String query) {
    if (_useRest) {
      _searchFilesRest(query);
    } else {
      _ws.sendMessage(
        jsonEncode({
          'action': 'search',
          'data': {'query': query, 'path': _currentPath},
        }),
      );
    }
  }

  Future<void> _searchFilesRest(String query) async {
    try {
      final data = await _http.searchFiles(query, _currentPath);
      final results = data['results'] as List? ?? [];
      if (results.isEmpty) {
        _addSystemMessage('🔍 Không tìm thấy "$query"');
      } else {
        final list = results
            .map((r) => '${r['isDirectory'] ? '📁' : '📄'} ${r['path']}')
            .join('\n');
        _addSystemMessage('🔍 ${results.length} kết quả:\n$list');
      }
    } catch (e) {
      _addSystemMessage('❌ Lỗi tìm kiếm: ${e.toString()}');
    }
  }

  // === Message Handlers (WebSocket only) ===
  void _handleMessage(Map<String, dynamic> data) {
    final type = data['type'] as String? ?? '';

    switch (type) {
      case 'connected':
        _workspaceInfo = data['workspace'];
        final engines = (data['chatEngines'] as List? ?? [])
            .map((e) => AiChatEngine.fromJson(e as Map<String, dynamic>))
            .toList();
        _setChatEngines(
          engines,
          defaultEngineId: data['defaultChatEngine'] as String?,
        );
        _addSystemMessage(data['message'] ?? 'Connected');
        listFiles('.');
        break;

      case 'file_list':
        final items = (data['items'] as List? ?? [])
            .map((e) => FileNode.fromJson(e as Map<String, dynamic>))
            .toList();
        _files = items;
        _currentPath = data['path'] ?? '.';
        notifyListeners();
        break;

      case 'file_content':
        _currentFilePath = data['path'];
        _currentFileContent = data['content'];
        _currentFileLanguage = data['language'];
        _currentTab = 2;
        notifyListeners();
        break;

      case 'file_saved':
        _addSystemMessage('✅ Đã lưu ${data['name']}');
        break;

      case 'file_changed':
        listFiles(_currentPath);
        break;

      case 'typing':
        _isTyping = data['isTyping'] ?? false;
        _typingStatus =
            data['status'] as String? ??
            (_isTyping ? _typingStatus : 'Đang chờ yêu cầu...');
        _typingAgentLabel = data['agentName'] as String? ?? _typingAgentLabel;
        _typingModelLabel = data['model'] as String? ?? _typingModelLabel;
        if (!_isTyping) {
          _resetTypingState();
        }
        notifyListeners();
        break;

      case 'ai_response':
        _isTyping = false;
        final isSuccess = data['success'] == true;
        final serverType = data['type'] as String? ?? '';

        String msgType;
        if (isSuccess) {
          msgType = 'success';
        } else if (serverType == 'help') {
          msgType = 'help';
        } else {
          msgType = 'agent_error';
        }

        final msg = ChatMessage.fromAgent({
          'message': data['message'] ?? '',
          'messageType': msgType,
          'agentLabel': data['agentName'] ?? 'AI',
          'modelLabel': data['model'] ?? '',
          'engineId': data['engine'] ?? _selectedChatEngineId,
        });
        _messages.add(msg);
        _resetTypingState();

        if (data['code'] != null && data['filePath'] != null) {
          _currentFilePath = data['filePath'];
          _currentFileContent = data['code'];
          _currentFileLanguage = data['language'] ?? 'dart';
        }
        notifyListeners();
        break;

      case 'terminal_started':
        _addTerminalOutput('▶ Running: ${data['command']}', 'system');
        break;

      case 'terminal_output':
        _addTerminalOutput(data['data'] ?? '', data['type'] ?? 'stdout');
        break;

      case 'terminal_done':
        _isRunning = false;
        final success = data['success'] == true;
        _addTerminalOutput(
          success ? '✅ Done (exit: 0)' : '❌ Failed (exit: ${data['exitCode']})',
          'system',
        );
        notifyListeners();
        break;

      case 'search_result':
        final results = data['results'] as List? ?? [];
        if (results.isEmpty) {
          _addSystemMessage('🔍 Không tìm thấy "${data['query']}"');
        } else {
          final list = results
              .map((r) => '${r['isDirectory'] ? '📁' : '📄'} ${r['path']}')
              .join('\n');
          _addSystemMessage('🔍 ${results.length} kết quả:\n$list');
        }
        break;

      case 'agent_error':
        _isTyping = false;
        _resetTypingState();
        final agentErrMsg = ChatMessage.fromAgent({
          'message': data['message'] ?? 'Unknown error',
          'messageType': 'agent_error',
          'agentLabel': data['agentName'] ?? 'AI',
          'modelLabel': data['model'] ?? '',
          'engineId': data['engine'] ?? _selectedChatEngineId,
        });
        _messages.add(agentErrMsg);
        notifyListeners();
        break;

      case 'error':
        _isTyping = false;
        _resetTypingState();
        _addSystemMessage('❌ ${data['message']}');
        break;
    }
  }

  void _handleConnection(bool connected) {
    if (!_useRest) {
      _isConnected = connected;
      if (connected) {
        _addSystemMessage('✅ Đã kết nối thành công! (WebSocket)');
      } else {
        _isTyping = false;
        _resetTypingState();
        _addSystemMessage('⚠️ Mất kết nối... đang thử kết nối lại.');
      }
      notifyListeners();
    }
  }

  void _setChatEngines(List<AiChatEngine> engines, {String? defaultEngineId}) {
    if (engines.isNotEmpty) {
      _chatEngines = engines;
    }

    String fallbackId = defaultEngineId ?? _chatEngines.first.id;
    for (final engine in _chatEngines) {
      if (engine.isDefault) {
        fallbackId = engine.id;
        break;
      }
    }

    final hasSelected = _chatEngines.any(
      (engine) => engine.id == _selectedChatEngineId,
    );
    if (!hasSelected) {
      _selectedChatEngineId = fallbackId;
    }
  }

  void retryLastMessage() {
    for (int i = _messages.length - 1; i >= 0; i--) {
      if (_messages[i].isUser) {
        sendChatMessage(_messages[i].message);
        return;
      }
    }
  }

  void _addSystemMessage(String text) {
    _messages.add(ChatMessage.system(text));
    notifyListeners();
  }

  void _resetTypingState() {
    _typingStatus = 'Đang chờ yêu cầu...';
    _typingAgentLabel = null;
    _typingModelLabel = null;
  }

  void _addTerminalOutput(String text, String type) {
    _terminalOutputs.add(TerminalOutput(text: text, type: type));
    notifyListeners();
  }

  // === Build ===
  Timer? _buildPollTimer;

  Future<void> startBuild({String mode = 'release'}) async {
    if (!_useRest) return;
    _buildState = 'building';
    _buildLogs.clear();
    _apkDownloadUrl = null;
    _addSystemMessage('🔨 Building APK ($mode)...');
    notifyListeners();

    try {
      await _http.buildApk(mode: mode);
      // Start polling for status
      _buildPollTimer?.cancel();
      _buildPollTimer = Timer.periodic(
        const Duration(seconds: 3),
        (_) => pollBuildStatus(),
      );
    } catch (e) {
      _buildState = 'error';
      _addSystemMessage('❌ Build failed: ${e.toString()}');
      notifyListeners();
    }
  }

  Future<void> pollBuildStatus() async {
    try {
      final data = await _http.getBuildStatus();
      final state = data['state'] as String? ?? 'idle';
      final logs = (data['logs'] as List? ?? []).cast<String>();

      _buildLogs.clear();
      _buildLogs.addAll(logs);

      if (state == 'success') {
        _buildState = 'success';
        _apkDownloadUrl = _http.getBuildDownloadUrl();
        _buildPollTimer?.cancel();
        _addSystemMessage('✅ Build thành công! Tải APK: $_apkDownloadUrl');
      } else if (state == 'error' || state == 'cancelled') {
        _buildState = state;
        _buildPollTimer?.cancel();
        _addSystemMessage('❌ Build $state');
      } else {
        _buildState = state;
      }
      notifyListeners();
    } catch (e) {
      // Network error, keep polling
    }
  }

  Future<void> cancelBuild() async {
    try {
      await _http.cancelBuild();
      _buildPollTimer?.cancel();
      _buildState = 'cancelled';
      _addSystemMessage('⚠️ Build đã bị hủy');
      notifyListeners();
    } catch (e) {
      _addSystemMessage('❌ Lỗi hủy build: ${e.toString()}');
    }
  }

  @override
  void dispose() {
    _msgSub?.cancel();
    _connSub?.cancel();
    _buildPollTimer?.cancel();
    _ws.dispose();
    super.dispose();
  }
}
