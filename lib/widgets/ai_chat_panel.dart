import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/ai_chat_engine.dart';
import '../providers/ide_provider.dart';
import 'message_bubble.dart';
import 'typing_indicator.dart';

class AiChatPanel extends StatefulWidget {
  const AiChatPanel({super.key});

  @override
  State<AiChatPanel> createState() => _AiChatPanelState();
}

class _AiChatPanelState extends State<AiChatPanel> {
  final TextEditingController _controller = TextEditingController();
  final ScrollController _scrollController = ScrollController();

  static const List<Map<String, String>> quickPrompts = [
    {'emoji': '🎯', 'label': 'Model', 'cmd': 'Tạo model '},
    {'emoji': '📱', 'label': 'Widget', 'cmd': 'Tạo widget '},
    {'emoji': '🔄', 'label': 'Provider', 'cmd': 'Tạo provider '},
    {'emoji': '⚙️', 'label': 'Service', 'cmd': 'Tạo service '},
    {'emoji': '📂', 'label': 'Files', 'cmd': 'Liệt kê files'},
    {'emoji': '📊', 'label': 'Status', 'cmd': 'trạng thái'},
    {'emoji': '🔍', 'label': 'Tìm', 'cmd': 'Tìm file '},
    {'emoji': '❓', 'label': 'Help', 'cmd': 'trợ giúp'},
  ];

  void _send(String text) {
    if (text.trim().isEmpty) return;
    final ide = context.read<IdeProvider>();
    if (!ide.selectedChatEngine.isAvailable) return;
    ide.sendChatMessage(text);
    _controller.clear();
    _scrollToBottom();
  }

  void _scrollToBottom() {
    Future.delayed(const Duration(milliseconds: 100), () {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<IdeProvider>(
      builder: (context, ide, child) {
        WidgetsBinding.instance.addPostFrameCallback((_) => _scrollToBottom());

        return Column(
          children: [
            _buildEngineSelector(ide),

            // Connection status
            _buildConnectionBar(ide),

            // Messages
            Expanded(
              child: ide.messages.isEmpty
                  ? _buildEmpty()
                  : ListView.builder(
                      controller: _scrollController,
                      padding: const EdgeInsets.symmetric(
                        vertical: 8,
                        horizontal: 4,
                      ),
                      itemCount: ide.messages.length + (ide.isTyping ? 1 : 0),
                      itemBuilder: (context, index) {
                        if (index == ide.messages.length && ide.isTyping) {
                          return TypingIndicator(
                            status: ide.typingStatus,
                            agentLabel:
                                ide.typingAgentLabel ??
                                ide.selectedChatEngine.name,
                            modelLabel:
                                ide.typingModelLabel ??
                                ide.selectedChatEngine.modelLabel,
                          );
                        }
                        return MessageBubble(message: ide.messages[index]);
                      },
                    ),
            ),

            // Quick prompts
            _buildQuickPrompts(),

            // Input
            _buildInput(ide),
          ],
        );
      },
    );
  }

  Widget _buildConnectionBar(IdeProvider ide) {
    final connected = ide.isConnected;
    final engine = ide.selectedChatEngine;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
      decoration: BoxDecoration(
        color: connected
            ? const Color(0xFF00E676).withValues(alpha: 0.08)
            : const Color(0xFFFF5252).withValues(alpha: 0.08),
        border: Border(
          bottom: BorderSide(
            color: connected
                ? const Color(0xFF00E676).withValues(alpha: 0.2)
                : const Color(0xFFFF5252).withValues(alpha: 0.2),
          ),
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 7,
            height: 7,
            decoration: BoxDecoration(
              color: connected
                  ? const Color(0xFF00E676)
                  : const Color(0xFFFF5252),
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: (connected
                          ? const Color(0xFF00E676)
                          : const Color(0xFFFF5252))
                      .withValues(alpha: 0.5),
                  blurRadius: 6,
                ),
              ],
            ),
          ),
          const SizedBox(width: 6),
          Text(
            connected
                ? 'Đã kết nối • ${engine.name}'
                : 'Chưa kết nối server',
            style: TextStyle(
              color: connected
                  ? const Color(0xFF00E676)
                  : const Color(0xFFFF5252),
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
          const Spacer(),
          if (connected && engine.isAvailable)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: const Color(0xFF6C63FF).withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(
                engine.modelLabel,
                style: const TextStyle(
                  color: Color(0xFF6C63FF),
                  fontSize: 10,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildQuickPrompts() {
    return Container(
      height: 38,
      margin: const EdgeInsets.only(bottom: 4),
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 8),
        itemCount: quickPrompts.length,
        itemBuilder: (context, index) {
          final p = quickPrompts[index];
          return Padding(
            padding: const EdgeInsets.symmetric(horizontal: 2),
            child: GestureDetector(
              onTap: () {
                final cmd = p['cmd']!;
                if (cmd.endsWith(' ')) {
                  _controller.text = cmd;
                  _controller.selection = TextSelection.fromPosition(
                    TextPosition(offset: cmd.length),
                  );
                } else {
                  _send(cmd);
                }
              },
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFF1A1A2E),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: const Color(0xFF6C63FF).withValues(alpha: 0.3),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(p['emoji']!, style: const TextStyle(fontSize: 12)),
                    const SizedBox(width: 4),
                    Text(
                      p['label']!,
                      style: const TextStyle(
                        color: Color(0xFF6C63FF),
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildEngineSelector(IdeProvider ide) {
    final selectedEngine = ide.selectedChatEngine;
    final engines = ide.chatEngines;

    return Container(
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 10),
      decoration: BoxDecoration(
        color: const Color(0xFF0D0D1A),
        border: Border(
          bottom: BorderSide(
            color: const Color(0xFF6C63FF).withValues(alpha: 0.12),
          ),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'AI Engine',
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.7),
              fontSize: 12,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.4,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              for (int i = 0; i < engines.length; i++) ...[
                if (i > 0) const SizedBox(width: 8),
                Expanded(
                  child: _buildEngineCard(
                    ide,
                    engine: engines[i],
                    isSelected: engines[i].id == selectedEngine.id,
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 8),
          Text(
            selectedEngine.description,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.38),
              fontSize: 11,
              height: 1.35,
            ),
          ),
          if (!selectedEngine.isAvailable &&
              selectedEngine.unavailableReason != null) ...[
            const SizedBox(height: 6),
            Text(
              selectedEngine.unavailableReason!,
              style: const TextStyle(
                color: Color(0xFFFFCB6B),
                fontSize: 11,
                height: 1.35,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildEngineCard(
    IdeProvider ide, {
    required AiChatEngine engine,
    required bool isSelected,
  }) {
    final accent = _engineAccent(engine.id);

    return GestureDetector(
      onTap: () => ide.selectChatEngine(engine.id),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: isSelected
              ? accent.withValues(alpha: 0.12)
              : const Color(0xFF1A1A2E),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isSelected
                ? accent.withValues(alpha: 0.6)
                : Colors.white.withValues(alpha: 0.08),
          ),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: accent.withValues(alpha: 0.16),
                    blurRadius: 14,
                    offset: const Offset(0, 6),
                  ),
                ]
              : null,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    engine.name,
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.92),
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                Icon(
                  engine.isAvailable
                      ? (isSelected ? Icons.check_circle : Icons.bolt_rounded)
                      : Icons.warning_amber_rounded,
                  color: engine.isAvailable ? accent : const Color(0xFFFFCB6B),
                  size: 16,
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              engine.modelLabel,
              style: TextStyle(
                color: accent.withValues(alpha: 0.95),
                fontSize: 11,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              engine.isAvailable ? 'Ready' : 'Setup required',
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.42),
                fontSize: 10,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInput(IdeProvider ide) {
    final selectedEngine = ide.selectedChatEngine;
    final canSend = ide.isConnected && selectedEngine.isAvailable;

    return Container(
      padding: EdgeInsets.only(
        left: 12,
        right: 8,
        top: 8,
        bottom: MediaQuery.of(context).padding.bottom + 8,
      ),
      decoration: BoxDecoration(
        color: const Color(0xFF0D0D1A),
        border: Border(
          top: BorderSide(
            color: const Color(0xFF6C63FF).withValues(alpha: 0.15),
          ),
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: Container(
              decoration: BoxDecoration(
                color: const Color(0xFF1A1A2E),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: const Color(0xFF6C63FF).withValues(alpha: 0.2),
                ),
              ),
              child: TextField(
                controller: _controller,
                style: const TextStyle(color: Colors.white, fontSize: 14),
                decoration: InputDecoration(
                  hintText: !ide.isConnected
                      ? 'Kết nối server trước...'
                      : selectedEngine.isAvailable
                      ? 'Nhập yêu cầu cho ${selectedEngine.name}...'
                      : '${selectedEngine.name} chưa sẵn sàng',
                  hintStyle: TextStyle(
                    color: Colors.white.withValues(alpha: 0.3),
                    fontSize: 13,
                  ),
                  border: InputBorder.none,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                ),
                enabled: canSend,
                onSubmitted: _send,
                textInputAction: TextInputAction.send,
              ),
            ),
          ),
          const SizedBox(width: 6),
          Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [Color(0xFF6C63FF), Color(0xFF00E5FF)],
              ),
              shape: BoxShape.circle,
            ),
            child: IconButton(
              onPressed: canSend ? () => _send(_controller.text) : null,
              icon: const Icon(
                Icons.send_rounded,
                color: Colors.white,
                size: 20,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmpty() {
    final engine = context.watch<IdeProvider>().selectedChatEngine;

    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: const LinearGradient(
                colors: [Color(0xFF6C63FF), Color(0xFF00E5FF)],
              ),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF6C63FF).withValues(alpha: 0.3),
                  blurRadius: 16,
                ),
              ],
            ),
            child: const Icon(
              Icons.smart_toy_rounded,
              color: Colors.white,
              size: 32,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            engine.name,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.7),
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            '${engine.modelLabel}\nVí dụ: "Tạo model User với name, email"',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.35),
              fontSize: 13,
            ),
          ),
        ],
      ),
    );
  }

  Color _engineAccent(String engineId) {
    switch (engineId) {
      case 'antigravity':
        return const Color(0xFF6C63FF);
      case 'codex':
      default:
        return const Color(0xFF00E5FF);
    }
  }
}
